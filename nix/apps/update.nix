{nixpkgs}: {
  mkUpdateApp = system: let
    pkgs = nixpkgs.legacyPackages.${system};
    update = pkgs.writeShellApplication {
      name = "update";
      runtimeInputs = with pkgs; [curl jq nix nodejs_22 python3 git];
      text = ''
        # REA's approved complete native bundle cannot be realized on other hosts.
        # Refuse before mutating any pins rather than silently freezing REA.
        updater_system="${system}"
        if [ "$updater_system" != x86_64-linux ]; then
          echo "Full update (including REA) requires an x86_64-linux updater host." >&2
          exit 1
        fi
        build_roots=$(mktemp -d "''${TMPDIR:-/tmp}/pi-nix-update.XXXXXX")
        echo "Keeping update build roots in $build_roots"
        npm_meta() {
          curl -fsSL "https://registry.npmjs.org/$1"
        }

        github_release() {
          local repo="$1" token="''${GITHUB_TOKEN:-}" release_url tag
          [ -n "$token" ] || token="''${GH_TOKEN:-}"
          if [ -n "$token" ]; then
            curl -fsSL -H "Authorization: Bearer $token" "https://api.github.com/repos/$repo/releases/latest"
          elif ! curl -fsSL "https://api.github.com/repos/$repo/releases/latest"; then
            # The public release redirect remains usable when the anonymous API is rate-limited.
            release_url=$(curl -fsSL -o /dev/null -w '%{url_effective}' "https://github.com/$repo/releases/latest")
            tag="''${release_url#"https://github.com/$repo/releases/tag/"}"
            [[ "$tag" =~ ^v?[0-9]+\.[0-9]+\.[0-9]+$ ]] || {
              echo "GitHub latest release did not resolve to a stable version tag for $repo" >&2
              return 1
            }
            jq -n --arg tag "$tag" '{tag_name: $tag}'
          fi
        }

        update_release_input() {
          local name="$1" repo="$2" release tag
          release=$(github_release "$repo")
          tag=$(echo "$release" | jq -er '.tag_name')
          [[ "$tag" =~ ^v?[0-9]+\.[0-9]+\.[0-9]+$ ]] || {
            echo "Expected stable release tag for $repo" >&2
            exit 1
          }
          python3 - "$repo" "$tag" <<'PY'
        import re
        import sys
        from pathlib import Path

        repo, tag = sys.argv[1:]
        path = Path("flake.nix")
        text, count = re.subn(rf'url = "github:{re.escape(repo)}(?:/[^"]+)?";', f'url = "github:{repo}/{tag}";', path.read_text())
        if count != 1:
            raise SystemExit(f"expected one release input URL for {repo}, got {count}")
        path.write_text(text)
        PY
          echo "$name: $tag"
        }

        resolve_build_hash() {
          local attr="$1" file="$2" field="$3" out code got
          set +e
          out=$(nix build ".#$attr" --out-link "$build_roots/$attr" 2>&1)
          code=$?
          set -e
          if [ "$code" -eq 0 ]; then
            return 0
          fi
          got=$(printf '%s\n' "$out" | sed -n 's/.*got:[[:space:]]*\(sha256-[^[:space:]]*\).*/\1/p' | tail -1)
          if [ -z "$got" ]; then
            printf '%s\n' "$out"
            exit "$code"
          fi
          python3 - "$attr" "$file" "$field" "$got" <<'PY'
        import re
        import sys
        from pathlib import Path

        attr, file, field, got = sys.argv[1:5]
        path = Path(file)
        if path.suffix == ".json":
            import json
            pin = json.loads(path.read_text())
            assert field in pin and isinstance(pin[field], str)
            pin[field] = got
            path.write_text(json.dumps(pin, indent=2) + "\n")
            raise SystemExit(0)
        text = path.read_text()
        body = r'(?:(?!^  [A-Za-z0-9_-]+ = ).)*?'
        pattern = rf'(^  {re.escape(attr)} = {body}{re.escape(field)} = )[^;]+(;)'
        text, count = re.subn(
            pattern,
            lambda m: f'{m.group(1)}"{got}"{m.group(2)}',
            text,
            count=1,
            flags=re.S | re.M,
        )
        if count != 1:
            raise SystemExit(f"expected one {field} substitution for {attr}, got {count}")
        path.write_text(text)
        PY
          nix build ".#$attr" --out-link "$build_roots/$attr"
        }

        update_ponytail() {
          local release version
          release=$(github_release "DietrichGebert/ponytail")
          version=$(echo "$release" | jq -er '.tag_name | sub("^v"; "")')
          python3 - "$version" <<'PY'
        import re
        import sys
        from pathlib import Path

        version = sys.argv[1]
        path = Path("overlays/pi-packages/default.nix")
        text = path.read_text()
        body = r'(?:(?!^  [A-Za-z0-9_-]+ = ).)*?'
        pattern = rf'(^  ponytail = {body}version = ")[^"]+(";{body}tag = ")[^"]+(";{body}hash = )[^;]+(;)'
        text, count = re.subn(
            pattern,
            lambda m: f'{m.group(1)}{version}{m.group(2)}v{version}{m.group(3)}prev.lib.fakeHash{m.group(4)}',
            text,
            count=1,
            flags=re.S | re.M,
        )
        if count != 1:
            raise SystemExit(f"expected one ponytail substitution, got {count}")
        path.write_text(text)
        PY
          resolve_build_hash "ponytail" "overlays/pi-packages/default.nix" "hash"
        }

        fill_missing_integrities() {
          local lock="$1" tmp key resolved archive integrity
          tmp=$(mktemp -d)
          while IFS=$'\t' read -r key resolved; do
            archive="$tmp/package.tgz"
            curl -fsSL "$resolved" -o "$archive"
            integrity=$(nix hash file --type sha512 --sri "$archive")
            jq --arg key "$key" --arg integrity "$integrity" \
              '.packages[$key].integrity = $integrity' "$lock" > "$lock.new"
            mv "$lock.new" "$lock"
          done < <(jq -r '
            .packages | to_entries[]
            | select(.key != "" and (.value.link // false | not)
              and .value.integrity == null
              and ((.value.resolved // "") | startswith("https://registry.npmjs.org/")))
            | [.key, .value.resolved] | @tsv
          ' "$lock")
          rm -rf "$tmp"
        }

        update_simple_npm() {
          local attr="$1" npm_name="$2" file="$3"
          local meta latest integrity tarball
          meta=$(npm_meta "$npm_name")
          latest=$(echo "$meta" | jq -er '."dist-tags".latest')
          integrity=$(echo "$meta" | jq -er --arg v "$latest" '.versions[$v].dist.integrity')
          tarball=$(echo "$meta" | jq -er --arg v "$latest" '.versions[$v].dist.tarball')
          [[ "$integrity" == sha512-* && "$tarball" == https://registry.npmjs.org/* ]] || {
            echo "Invalid npm metadata for $npm_name $latest" >&2
            exit 1
          }
          python3 - "$attr" "$latest" "$integrity" "$tarball" "$file" <<'PY'
        import re
        import sys
        from pathlib import Path

        attr, version, integrity, tarball, file = sys.argv[1:6]
        path = Path(file)
        text = path.read_text()
        body = r'(?:(?!^  [A-Za-z0-9_-]+ = ).)*?'
        pattern = rf'({re.escape(attr)} = {body}version = ")[^"]+(";{body}url = ")[^"]+(";{body}hash = ")[^"]+(";)'
        text, count = re.subn(
            pattern,
            lambda m: f'{m.group(1)}{version}{m.group(2)}{tarball}{m.group(3)}{integrity}{m.group(4)}',
            text,
            count=1,
            flags=re.S | re.M,
        )
        if count != 1:
            raise SystemExit(f"expected one substitution for {attr}, got {count}")
        path.write_text(text)
        PY
        }

        update_pi_package() {
          local attr="$1" npm_name="$2" lock_dir="$3" package_filter="''${4:-.}"
          local source_file="''${5:-overlays/pi-packages/default.nix}"
          local encoded meta latest integrity tarball tmp
          encoded="$npm_name"
          if [[ "$npm_name" == @*/* ]]; then
            encoded="''${npm_name/\//%2f}"
          fi
          meta=$(npm_meta "$encoded")
          latest=$(echo "$meta" | jq -er '."dist-tags".latest')
          [[ "$latest" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Expected stable npm release for $npm_name" >&2; exit 1; }
          integrity=$(echo "$meta" | jq -er --arg v "$latest" '.versions[$v].dist.integrity')
          tarball=$(echo "$meta" | jq -er --arg v "$latest" '.versions[$v].dist.tarball')
          [[ "$integrity" == sha512-* && "$tarball" == https://registry.npmjs.org/* ]] || {
            echo "Invalid npm metadata for $npm_name $latest" >&2
            exit 1
          }

          tmp=$(mktemp -d)
          curl -fsSL "$tarball" | tar -xz -C "$tmp"
          jq "$package_filter" "$tmp/package/package.json" > "$tmp/package/package.json.nix"
          mv "$tmp/package/package.json.nix" "$tmp/package/package.json"
          # Published locks/vendor trees can freeze dependencies or omit registry integrity.
          rm -f "$tmp/package/package-lock.json" "$tmp/package/npm-shrinkwrap.json"
          rm -rf "$tmp/package/node_modules"
          (cd "$tmp/package" && npm install --package-lock-only --ignore-scripts --omit=dev --legacy-peer-deps --no-audit --no-fund >/dev/null)
          fill_missing_integrities "$tmp/package/package-lock.json"
          cp "$tmp/package/package-lock.json" "$lock_dir/package-lock.json"
          rm -rf "$tmp"

          python3 - "$attr" "$latest" "$integrity" "$source_file" <<'PY'
        import re
        import sys
        from pathlib import Path

        attr, version, integrity, source_file = sys.argv[1:5]
        path = Path(source_file)
        text = path.read_text()
        body = r'(?:(?!^  [A-Za-z0-9_-]+ = ).)*?'
        pattern = rf'(^  {re.escape(attr)} = {body}version = ")[^"]+(";{body}hash = ")[^"]+(";{body}npmDepsHash = )[^;]+(;)'
        text, count = re.subn(
            pattern,
            lambda m: f'{m.group(1)}{version}{m.group(2)}{integrity}{m.group(3)}prev.lib.fakeHash{m.group(4)}',
            text,
            count=1,
            flags=re.S | re.M,
        )
        if count != 1:
            raise SystemExit(f"expected one substitution for {attr}, got {count}")
        path.write_text(text)
        PY

          resolve_build_hash "$attr" "$source_file" "npmDepsHash"
        }

        update_ux_ui_skills() {
          local release tag version rev source_meta source_path tmp
          release=$(github_release "plugin87/ux-ui-agent-skills")
          tag=$(echo "$release" | jq -er '.tag_name')
          [[ "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Expected stable UX/UI tag" >&2; exit 1; }
          version="''${tag#v}"
          rev=$(git ls-remote --tags https://github.com/plugin87/ux-ui-agent-skills.git "refs/tags/$tag" "refs/tags/$tag^{}" | awk 'NR == 1 {rev=$1} /\^\{\}$/ {rev=$1} END {print rev}')
          [[ "$rev" =~ ^[0-9a-f]{40}$ ]] || { echo "Cannot resolve immutable UX/UI release" >&2; exit 1; }
          source_meta=$(nix store prefetch-file --unpack --json "https://github.com/plugin87/ux-ui-agent-skills/archive/$rev.tar.gz")
          source_path=$(echo "$source_meta" | jq -er '.storePath')
          jq -e --arg version "$version" '.version == $version' "$source_path/package.json" >/dev/null
          tmp=$(mktemp -d)
          jq -f pkgs/ux-ui-agent-skills/package-filter.jq "$source_path/package.json" > "$tmp/package.json"
          (cd "$tmp" && npm install --package-lock-only --ignore-scripts --omit=dev --legacy-peer-deps --no-audit --no-fund >/dev/null)
          fill_missing_integrities "$tmp/package-lock.json"
          cp "$tmp/package-lock.json" pkgs/ux-ui-agent-skills/package-lock.json
          jq -n --arg version "$version" --arg rev "$rev" --arg hash "$(echo "$source_meta" | jq -er '.hash')" \
            '{version: $version, rev: $rev, hash: $hash, npmDepsHash: "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="}' > pkgs/ux-ui-agent-skills/pin.json
          rm -rf "$tmp"
          resolve_build_hash "ux-ui-agent-skills" "pkgs/ux-ui-agent-skills/pin.json" "npmDepsHash"
        }

        update_release_input "pi-upstream" "earendil-works/pi"
        update_release_input "hunk" "modem-dev/hunk"
        update_release_input "taste-skill" "Leonxlnx/taste-skill"
        nix flake update
        # Reconcile only the existing Hunk dependency paths under the selected stable release.
        nix flake update hunk/bun2nix hunk/systems hunk/bun2nix/flake-parts hunk/bun2nix/treefmt-nix

        update_simple_npm "pi-vim" "pi-vim" "overlays/pi-vim/default.nix"
        update_simple_npm "axe" "axe-core" "overlays/badwater-screenshot/browser.nix"
        update_pi_package "rpiv-todo" "@juicesharp/rpiv-todo" "pkgs/rpiv-todo"
        python3 ${./update-rpiv.py} pkgs/rpiv-todo/package-lock.json pkgs/rpiv/pin.json
        update_pi_package "pi-archimedes" "pi-archimedes" "pkgs/pi-archimedes"
        update_pi_package "pi-subagents" "pi-subagents" "pkgs/pi-subagents"
        update_pi_package "remote-pi" "remote-pi" "pkgs/remote-pi" "$(cat pkgs/remote-pi/host-peers.jq) | del(.devDependencies)"
        update_pi_package "pi-open-tui" "pi-open-tui" "pkgs/pi-open-tui" 'del(.devDependencies, .peerDependencies)'
        update_pi_package "pi-agy-tether" "pi-agy-tether" "pkgs/pi-agy-tether" 'del(.devDependencies, .peerDependencies)'
        update_pi_package "pi-wait-what" "@narumitw/pi-wait-what" "pkgs/pi-wait-what" "del(.devDependencies, .peerDependencies)"
        update_pi_package "pi-lsp" "@narumitw/pi-lsp" "pkgs/pi-lsp" "del(.devDependencies, .peerDependencies)"
        update_pi_package "pi-chrome-devtools" "@narumitw/pi-chrome-devtools" "pkgs/pi-chrome-devtools" "del(.devDependencies, .peerDependencies)"
        update_pi_package "pi-btw" "@narumitw/pi-btw" "pkgs/pi-btw" "del(.devDependencies, .peerDependencies)"
        update_pi_package "pi-goal" "@narumitw/pi-goal" "pkgs/pi-goal" "del(.devDependencies, .peerDependencies)"
        update_ponytail
        python3 ${./audit-rea-ghidra.py}
        update_pi_package "rea" "rea-agents" "pkgs/rea" "$(cat pkgs/rea/package-filter.jq)" "overlays/rea/default.nix"
        update_ux_ui_skills
        python3 ${./update-community.py} pkgs/community-skills/pins.json

        nix build .#pi-coding-agent .#pi-vim .#pi-search .#pi-search-mcp .#hunk-review .#rpiv-todo .#pi-archimedes .#pi-subagents .#remote-pi .#pi-open-tui .#ponytail .#pi-wait-what .#pi-lsp .#pi-chrome-devtools .#pi-btw .#pi-goal .#rea .#badwater-craft-mcp .#badwater-gitlab .#badwater-screenshot .#ux-ui-agent-skills .#pi-taste-skill .#pi-cook .#pi-apple-design .#checks.${system}.visual-skills .#checks.${system}.pi-open-tui .#checks.${system}.community-skills .#checks.${system}.rpiv-components .#checks.${system}.pi-agy-tether .#checks.${system}.charles-skills --out-link "$build_roots/packages"
        nix run .#fmt
      '';
    };
  in {
    type = "app";
    program = nixpkgs.lib.getExe update;
  };
}
