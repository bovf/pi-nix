{hunk}: final: prev: let
  mkNarumirunaExtension = {
    pname,
    version,
    hash,
    npmDepsHash,
    lockFile,
    description,
    forceEmptyCache ? false,
  }:
    prev.buildNpmPackage rec {
      inherit pname version npmDepsHash forceEmptyCache;

      src = prev.fetchurl {
        url = "https://registry.npmjs.org/@narumitw/${pname}/-/${pname}-${version}.tgz";
        inherit hash;
      };

      sourceRoot = "package";
      dontNpmBuild = true;
      npmFlags = ["--legacy-peer-deps" "--omit=dev"];
      npmInstallFlags = ["--legacy-peer-deps" "--omit=dev"];
      npm_config_legacy_peer_deps = "true";

      postPatch = ''
        cp package.json package.json.upstream
        ${prev.jq}/bin/jq 'del(.devDependencies, .peerDependencies)' package.json > package.json.nix
        mv package.json.nix package.json
        cp ${lockFile} package-lock.json
      '';

      installPhase = ''
        runHook preInstall
        mv package.json.upstream package.json
        rm package-lock.json
        mkdir -p $out
        cp -r . $out/
        runHook postInstall
      '';

      meta = {
        inherit description;
        homepage = "https://github.com/narumiruna/pi-extensions/tree/main/extensions/${pname}";
        license = prev.lib.licenses.mit;
        platforms = prev.lib.platforms.unix;
      };
    };
in {
  piPackages =
    {
      taste-skill = {
        name = "taste-skill";
        package = final.pi-taste-skill;
      };

      cook = {
        name = "cook";
        package = final.pi-cook;
      };

      apple-design = {
        name = "apple-design";
        package = final.pi-apple-design;
      };

      hunk-review = {
        name = "hunk-review";
        package = hunk.packages.${final.stdenv.hostPlatform.system}.hunk;
      };

      rpiv-todo = {
        name = "rpiv-todo";
        package = final.rpiv-todo;
      };

      pi-archimedes = {
        name = "pi-archimedes";
        package = final.pi-archimedes;
      };

      pi-subagents = {
        name = "pi-subagents";
        package = final.pi-subagents;
      };

      badwater-gitlab = {
        name = "badwater-gitlab";
        package = final.badwater-gitlab;
      };

      remote-pi = {
        name = "remote-pi";
        package = final.remote-pi;
      };

      pi-open-tui = {
        name = "pi-open-tui";
        package = final.pi-open-tui;
      };

      pi-agy-tether = {
        name = "pi-agy-tether";
        package = final.pi-agy-tether;
      };

      ponytail = {
        name = "ponytail";
        package = final.ponytail;
      };

      pi-wait-what = {
        name = "pi-wait-what";
        package = final.pi-wait-what;
      };

      pi-lsp = {
        name = "pi-lsp";
        package = final.pi-lsp;
      };

      pi-chrome-devtools = {
        name = "pi-chrome-devtools";
        package = final.pi-chrome-devtools;
      };

      pi-btw = {
        name = "pi-btw";
        package = final.pi-btw;
      };

      pi-goal = {
        name = "pi-goal";
        package = final.pi-goal;
      };
    }
    // prev.lib.genAttrs ["rpiv-btw" "rpiv-ask-user-question" "rpiv-skill-changelog" "rpiv-skill-create-handoff"] (name: {
      inherit name;
      package = final.${name};
    })
    // prev.lib.genAttrs (["i-have-adhd" "spec-kit" "unslop-anything" "anti-slop" "humanlayer-skills" "charles-skills"]
      ++ prev.lib.optionals (prev.stdenv.hostPlatform.system == "x86_64-linux") ["raea" "pixelcore" "sculta"])
    (name: {
      inherit name;
      package = final."pi-${name}";
    })
    // prev.lib.optionalAttrs prev.stdenv.hostPlatform.isLinux {
      badwater-screenshot = {
        name = "badwater-screenshot";
        package = final.badwater-screenshot;
      };
      ux-ui-agent-skills = {
        name = "ux-ui-agent-skills";
        package = final.ux-ui-agent-skills;
      };
    };

  pi-wait-what = mkNarumirunaExtension {
    pname = "pi-wait-what";
    version = "0.13.1";
    hash = "sha512-X7MfQNMUmqsO+U4fuPwR+Kdva574iLh+tyo/jHrun19JXjvU+r7Db9LLfpNfX2+4q6aRaGZkSviMa3mBeKcN9Q==";
    npmDepsHash = "sha256-+S6XWIYt6mP8huazbn49z2h60EuGDbmlmuCnWE5uvmY=";
    lockFile = ../../pkgs/pi-wait-what/package-lock.json;
    description = "Pause Pi and ask it to explain surprising actions";
    forceEmptyCache = true;
  };

  pi-lsp = mkNarumirunaExtension {
    pname = "pi-lsp";
    version = "0.49.14";
    hash = "sha512-r3e8JyL+UPW7feSTJacnWc4JbZj/VmhG2s4jHZl5ylzeFi2NhDF2LEnXaQLwP41igLH2nWqAyg7DRz3z+n5kmg==";
    npmDepsHash = "sha256-Yp631Q7sVjuR0SQf6zqvNZTOkiDNuDPa3yCSx1J4uU4=";
    lockFile = ../../pkgs/pi-lsp/package-lock.json;
    description = "Configurable language-server tools for Pi";
    forceEmptyCache = true;
  };

  pi-chrome-devtools = mkNarumirunaExtension {
    pname = "pi-chrome-devtools";
    version = "0.54.7";
    hash = "sha512-Jh8dSr9Rtg0IsTIcfVjj1e6nP/Aa57/LwJydb8ANy4/j/F7izBINJ7LUciRYIMS3vYn2eXUmgnfz4eTa/kfFFQ==";
    npmDepsHash = "sha256-tTcBf9n1yCItKO3AcsikdlUxxTU05GNrzg9hP5vRT2I=";
    lockFile = ../../pkgs/pi-chrome-devtools/package-lock.json;
    description = "Chrome DevTools Protocol tools for Pi";
  };

  pi-btw = mkNarumirunaExtension {
    pname = "pi-btw";
    version = "0.66.0";
    hash = "sha512-D9GVr9C87tsleb/CFBuV2mnzj3FcIMt//O8G+pNysLuZ4Kr5MmQcvVCHzvAKqVrhkVZsMZoxx1m5uXxAAl1dkw==";
    npmDepsHash = "sha256-KgYYMW+iWWYqXVX4iT7Cfo5U83j5PPjtc2jMly1Hnao=";
    lockFile = ../../pkgs/pi-btw/package-lock.json;
    description = "Side-question command for Pi";
    forceEmptyCache = true;
  };

  pi-goal = mkNarumirunaExtension {
    pname = "pi-goal";
    version = "0.55.13";
    hash = "sha512-kJYjfI8mw+tOICtf8SoyXc9WCAUUDXRkoytgkMeLvep6nnUJ6HBKORzkHHNegXZXNs9XR0HgzN0NvvB4qwL6OQ==";
    npmDepsHash = "sha256-28ZcIE+y+jrpMcn6Elp7WwPBFgBKx9zUB74PZlv9I7E=";
    lockFile = ../../pkgs/pi-goal/package-lock.json;
    description = "Persistent goal mode for Pi";
  };

  ponytail = prev.stdenvNoCC.mkDerivation {
    pname = "ponytail";
    version = "5.3.3";

    src = prev.fetchFromGitHub {
      owner = "DietrichGebert";
      repo = "ponytail";
      tag = "v5.3.3";
      hash = "sha256-CY0EifTY0UVc6/FPGVJjEfYEf/8QLsINQmoYYKZYh98=";
    };

    installPhase = ''
      runHook preInstall
      mkdir -p $out
      cp -r . $out/
      runHook postInstall
    '';

    meta = {
      description = "Lazy senior dev mode for AI agents";
      homepage = "https://github.com/DietrichGebert/ponytail";
      license = prev.lib.licenses.mit;
      platforms = prev.lib.platforms.unix;
    };
  };

  pi-archimedes = let
    pi = final.pi-coding-agent;
    footerCheck = let
      success = "PASS: actual packaged footer, real Git ahead=1, Pi dark/light themes, 28 renders; no prompt";
    in ''
      fixture=$(mktemp -d "$TMPDIR/archimedes-footer.XXXXXXXX")
      mkdir "$fixture/home" "$fixture/tmp"
      status=0
      (
        cd "$fixture/home"
        env -i HOME="$fixture/home" TMPDIR="$fixture/tmp" \
          PATH=${prev.lib.makeBinPath [pi.nodejs prev.git prev.bash prev.coreutils]} \
          GIT_CONFIG_NOSYSTEM=1 PI_OFFLINE=1 \
          ${prev.coreutils}/bin/timeout --kill-after=5s 60s \
          ${pi.nodejs}/bin/node ${../../tests/archimedes-footer.mjs} \
          ${pi} "$out"
      ) > "$fixture/stdout" 2> "$fixture/stderr" || status=$?
      if [ "$status" -ne 0 ] || [ -s "$fixture/stderr" ] || ! grep -Fxq '${success}' "$fixture/stdout"; then
        cat "$fixture/stdout" "$fixture/stderr" >&2
        echo "ERROR: PI_ARCHIMEDES_FOOTER_REGRESSION: refusing Archimedes and dependent generation builds." >&2
        echo "Pi ${pi.version}: ${pi}; Archimedes: $out; test exit status: $status." >&2
        echo "Check deadline: 60 seconds (timeout exits 124; forced kill exits 137)." >&2
        echo "Inspect the footer/theme/loader diagnostics above; do not bypass this compatibility check." >&2
        exit 1
      fi
      cat "$fixture/stdout"
      rm -rf "$fixture"
    '';
  in
    prev.buildNpmPackage rec {
      pname = "pi-archimedes";
      version = "2.16.0";

      src = prev.fetchurl {
        url = "https://registry.npmjs.org/pi-archimedes/-/pi-archimedes-${version}.tgz";
        hash = "sha512-L5J2Hgdx0cwH/xBQ9O2LrrgV0meDRTmeJVscasIa43wg83jGsVSkgqhuKB6fKp2+bTCUxoyeFF7qWNADyLerKw==";
      };

      sourceRoot = "package";
      npmDepsHash = "sha256-kzkeiI7PmxmtmCYL785M5L/mOm5bE4Xelkb9/i8va/4=";
      dontNpmBuild = true;
      npmFlags = ["--legacy-peer-deps" "--omit=dev"];
      npmInstallFlags = ["--legacy-peer-deps" "--omit=dev"];
      npm_config_legacy_peer_deps = "true";

      postPatch = ''
        cp ${../../pkgs/pi-archimedes/package-lock.json} package-lock.json
      '';

      postFixup = ''
        substituteInPlace "$out/src/index.ts" \
          --replace-fail 'isPluginEnabled("image-paste")' 'false /* Pi core owns clipboard image handling. */' \
          --replace-fail 'isPluginEnabled("subagent")' 'false /* pi-subagents owns delegation. */'
        # Archimedes 2.10 fixes the footer color upstream; no compatibility patch.
      '';

      installPhase = ''
        runHook preInstall
        mkdir -p $out
        cp -r . $out/
        runHook postInstall
      '';

      # A passthru test alone would not block Home Manager/NixOS generation builds.
      doInstallCheck = true;
      installCheckPhase = ''
        runHook preInstallCheck
        ${footerCheck}
        runHook postInstallCheck
      '';

      meta = {
        description = "Integrated extension suite for the Pi coding agent";
        homepage = "https://github.com/danielcherubini/pi-archimedes";
        license = prev.lib.licenses.mit;
        platforms = prev.lib.platforms.unix;
      };
    };

  rpiv-todo = prev.buildNpmPackage rec {
    pname = "rpiv-todo";
    version = "2.16.0";

    src = prev.fetchurl {
      url = "https://registry.npmjs.org/@juicesharp/rpiv-todo/-/rpiv-todo-${version}.tgz";
      hash = "sha512-grswKNfdkIWOhKTeMen3jW3vzVmgV7bTBjyoi3EhnTXASG40+t04RbPb68ww+oqkqbjiTnxHZGvGwwaCzUZ1Fw==";
    };

    sourceRoot = "package";
    npmDepsHash = "sha256-OHl8y0FjsXAEfxyOSTML06jBNsXxhYK9pqiEdWh3gxA=";
    dontNpmBuild = true;
    npmFlags = ["--legacy-peer-deps"];
    npmInstallFlags = ["--legacy-peer-deps"];
    npm_config_legacy_peer_deps = "true";

    postPatch = ''
      cp ${../../pkgs/rpiv-todo/package-lock.json} package-lock.json
    '';

    installPhase = ''
      runHook preInstall
      mkdir -p $out
      cp -r . $out/
      runHook postInstall
    '';

    meta = {
      description = "Pi todo extension package";
      homepage = "https://pi.dev/packages/@juicesharp/rpiv-todo";
      license = prev.lib.licenses.mit;
      platforms = prev.lib.platforms.unix;
    };
  };

  pi-agy-tether = prev.buildNpmPackage rec {
    pname = "pi-agy-tether";
    version = "0.1.8";
    src = prev.fetchurl {
      url = "https://registry.npmjs.org/pi-agy-tether/-/pi-agy-tether-${version}.tgz";
      hash = "sha512-m56V0kSru57De4g7MihOpnIPCDrJ+NGH2FDbsNclNXIM+7hs5n0PHf/RTAiVrc9SMASWOEv/aGV/CbWTj6wAmA==";
    };
    npmDepsHash = "sha256-3oiHTHkt4Ks/lmT8YF9/NUj7Rq0mryaCSpKE9fbrgf8=";
    nodejs = final.pi-coding-agent.nodejs;
    sourceRoot = "package";
    dontNpmBuild = true;
    npmFlags = ["--legacy-peer-deps" "--omit=dev" "--ignore-scripts"];
    npmInstallFlags = npmFlags;
    npm_config_legacy_peer_deps = "true";
    patches = [../../pkgs/pi-agy-tether/passive-start.patch];
    postPatch = ''
      mv package.json package.json.upstream
      ${prev.jq}/bin/jq 'del(.devDependencies, .peerDependencies)' package.json.upstream > package.json
      cp ${../../pkgs/pi-agy-tether/package-lock.json} package-lock.json
    '';
    installPhase = ''
      runHook preInstall
      install -Dm644 package.json.upstream "$out/package.json"
      cp -r index.ts src node_modules README.md SOURCE.md CHANGELOG.md docs LICENSE "$out/"
      runHook postInstall
    '';
    meta = {
      description = "Pi tether for a separately installed official Antigravity CLI";
      homepage = "https://github.com/kyraneth/pi-agy-tether";
      license = prev.lib.licenses.mit;
      platforms = ["x86_64-linux" "aarch64-linux" "aarch64-darwin"];
    };
  };

  pi-open-tui = prev.buildNpmPackage rec {
    pname = "pi-open-tui";
    version = "0.4.10";
    src = prev.fetchurl {
      url = "https://registry.npmjs.org/pi-open-tui/-/pi-open-tui-${version}.tgz";
      hash = "sha512-feKaxcrfnVlAI0a6nU3NexBTEdE29pCmrDFv4c5JUhC+GZ20iGcR4d3X/MV72SuCUsQyNjYpegDQaNq17QrfTQ==";
    };
    sourceRoot = "package";
    npmDepsHash = "sha256-Rjv/TAa0TtknzHVxn1NHd66gzOniutyP2ihTk8PDgkc=";
    npmDepsFetcherVersion = 2;
    dontNpmBuild = true;
    npmFlags = ["--legacy-peer-deps" "--omit=dev" "--ignore-scripts"];

    postPatch = ''
      mv package.json package.json.upstream
      ${prev.jq}/bin/jq 'del(.devDependencies, .peerDependencies)' package.json.upstream > package.json
      cp ${../../pkgs/pi-open-tui/package-lock.json} package-lock.json
      # Automatic footer decoration must not launch project commands before trust.
      substituteInPlace extensions/open-tui/index.ts \
        --replace-fail 'if (!segs.gitBranch && !segs.gitStatus)' 'if (!ctx.isProjectTrusted() || (!segs.gitBranch && !segs.gitStatus))'
      substituteInPlace extensions/open-tui/runtime.ts \
        --replace-fail 'if (!matchesDef(cwd, def)) continue;' 'if (!matchesDef(cwd, def)) continue; if (!projectTrusted) return { name: def.name };'
    '';
    installPhase = ''
      runHook preInstall
      mkdir -p "$out/node_modules/@earendil-works"
      cp -r extensions LICENSE "$out/"
      cp package.json.upstream "$out/package.json"
      cp -r node_modules/diff "$out/node_modules/"
      for peer in pi-ai pi-coding-agent pi-tui; do
        ln -s ${final.pi-coding-agent}/lib/pi/node_modules/@earendil-works/"$peer" "$out/node_modules/@earendil-works/$peer"
      done
      runHook postInstall
    '';
    meta = {
      description = "Open TUI header, editor and footer for Pi";
      homepage = "https://github.com/OldSuns/pi-open-tui";
      license = prev.lib.licenses.mit;
      platforms = prev.lib.platforms.unix;
    };
  };

  pi-subagents = prev.buildNpmPackage rec {
    pname = "pi-subagents";
    version = "0.90.0";

    src = prev.fetchurl {
      url = "https://registry.npmjs.org/pi-subagents/-/pi-subagents-${version}.tgz";
      hash = "sha512-C8fc4uXluFCiE9GhTlepSeYPOCZ44v4DfUMa8KTy7DS/6YKGay+ap96d7BzenlkUlM17dnlLUtbB5DlDJOMJ5Q==";
    };

    sourceRoot = "package";
    npmDepsHash = "sha256-wCYHzIyF8iNB0ZqCidsV1QyzV5zVXuDjTvFmYrmBNTc=";
    npmDepsFetcherVersion = 2;
    dontNpmBuild = true;
    npmFlags = ["--legacy-peer-deps" "--omit=dev"];
    npmInstallFlags = ["--legacy-peer-deps" "--omit=dev"];
    npm_config_legacy_peer_deps = "true";

    postPatch = ''
      cp ${../../pkgs/pi-subagents/package-lock.json} package-lock.json
    '';

    installPhase = ''
      runHook preInstall
      mkdir -p $out
      cp -r . $out/
      runHook postInstall
    '';

    meta = {
      description = "Pi extension for delegating tasks to subagents";
      homepage = "https://github.com/nicobailon/pi-subagents";
      license = prev.lib.licenses.mit;
      platforms = prev.lib.platforms.unix;
    };
  };

  remote-pi = prev.buildNpmPackage rec {
    pname = "remote-pi";
    version = "0.7.0";

    src = prev.fetchurl {
      url = "https://registry.npmjs.org/remote-pi/-/remote-pi-${version}.tgz";
      hash = "sha512-L2kMTFiuqn5j6NU+Re7M1bOMeRJGBsyp8IrlTSWFF7H7JHzjtBjnOMbCOMuNlN4vkeLLYURXXbsrOCOrE6b4hQ==";
    };

    sourceRoot = "package";
    npmDepsHash = "sha256-ibSGIf7iNqAo9PM5VEBxZRUYtk2aob6Ic1bVDmAytCc=";
    npmDepsFetcherVersion = 2;
    dontNpmBuild = true;
    npmFlags = ["--legacy-peer-deps" "--omit=dev"];
    npmInstallFlags = ["--legacy-peer-deps" "--omit=dev"];
    npm_config_legacy_peer_deps = "true";

    postPatch = ''
      ${prev.jq}/bin/jq -f ${../../pkgs/remote-pi/host-peers.jq} package.json > package.json.upstream
      ${prev.jq}/bin/jq 'del(.devDependencies)' package.json.upstream > package.json.nix
      mv package.json.nix package.json
      cp ${../../pkgs/remote-pi/package-lock.json} package-lock.json
    '';

    installPhase = ''
      runHook preInstall
      mv package.json.upstream package.json
      rm package-lock.json
      mkdir -p $out
      cp -r . $out/
      # Standalone CLI/native ESM consumers cannot use Pi's extension aliases.
      # Link the same host modules, never private npm copies of the peers.
      host=${final.pi-coding-agent}/lib/pi/node_modules
      mkdir -p $out/node_modules/@earendil-works
      ln -s "$host/@earendil-works/pi-coding-agent" $out/node_modules/@earendil-works/pi-coding-agent
      ln -s "$host/@earendil-works/pi-tui" $out/node_modules/@earendil-works/pi-tui
      ln -s "$host/typebox" $out/node_modules/typebox
      runHook postInstall
    '';

    meta = {
      description = "Mobile remote control and local agent mesh for Pi";
      homepage = "https://github.com/jacobaraujo7/remote_pi";
      license = prev.lib.licenses.mit;
      platforms = prev.lib.platforms.unix;
    };
  };
}
