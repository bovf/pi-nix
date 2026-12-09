# Only individually selected components become runtime dependencies. Never install the workspace.
{}: final: prev: let
  inherit (prev) lib;
  pin = builtins.fromJSON (builtins.readFile ../../pkgs/rpiv/pin.json);
  src = assert lib.assertMsg (pin.version == final.rpiv-todo.version) "Update the RPIV component pin with rpiv-todo";
    prev.fetchzip {
      url = "https://codeload.github.com/juicesharp/rpiv-mono/tar.gz/${pin.rev}";
      extension = "tar.gz";
      inherit (pin) hash;
    };
  node = final.pi-coding-agent.nodejs;
  meta = {
    homepage = "https://github.com/juicesharp/rpiv-mono";
    license = lib.licenses.mit;
    platforms = lib.platforms.unix;
  };
  # Upstream publishes TypeScript without compilation. npm's own packlist keeps
  # workspace tests, development dependencies and sibling extensions out.
  extension = name: usesConfig:
    prev.runCommand "rpiv-${name}-${pin.version}" {
      pname = "rpiv-${name}";
      inherit (pin) version;
      inherit meta;
      nativeBuildInputs = [node prev.jq];
    } ''
      export HOME="$TMPDIR/home"
      mkdir -p "$HOME" "$out"
      pack() (
        cd "${src}/packages/rpiv-$1"
        jq -e --arg name "@juicesharp/rpiv-$1" --arg v '${pin.version}' '.name==$name and .version==$v' package.json >/dev/null
        tarball=$(npm pack --offline --ignore-scripts --workspaces=false --silent --pack-destination "$TMPDIR")
        tar -xzf "$TMPDIR/$tarball" --strip-components=1 -C "$2"
        cp "${src}/LICENSE" "$2/LICENSE"
      )
      pack ${name} "$out"
      jq -e '.pi.extensions == ["./index.ts"] and (.dependencies // {} | keys) == ${
        if usesConfig
        then ''["@juicesharp/rpiv-config"]''
        else "[]"
      }' "$out/package.json" >/dev/null
      ${lib.optionalString usesConfig ''
        mkdir -p "$out/node_modules/@juicesharp/rpiv-config"
        pack config "$out/node_modules/@juicesharp/rpiv-config"
        jq -e '(.dependencies // {}) == {}' "$out/node_modules/@juicesharp/rpiv-config/package.json" >/dev/null
      ''}
    '';
  skill = name: helpers:
    prev.runCommand "rpiv-skill-${name}-${pin.version}" {
      pname = "rpiv-skill-${name}";
      inherit (pin) version;
      inherit meta;
      nativeBuildInputs = [prev.python3];
    } ''
      dest="$out/skills/rpiv-${name}"
      mkdir -p "$dest/helpers"
      cp ${src}/LICENSE "$out/"
      for helper in ${lib.escapeShellArgs helpers}; do
        cp "${src}/packages/rpiv-pi/skills/_shared/$helper.mjs" "$dest/helpers/"
      done
      python ${../../pkgs/rpiv/port-skill.py} ${src}/packages/rpiv-pi/skills/${name}/SKILL.md "$out" ${name} ${node}/bin/node
    '';
in {
  rpiv-btw = extension "btw" false;
  rpiv-ask-user-question = extension "ask-user-question" true;
  rpiv-skill-changelog = skill "changelog" ["changelog-bootstrap"];
  rpiv-skill-create-handoff = skill "create-handoff" ["now" "git-context"];
}
