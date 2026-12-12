{pi-upstream, ...}: final: prev: let
  # shortcut: upstream v1.10.0 left nix/model-catalog.json on a pre-release snapshot
  # missing gpt-6.3-astra; drop this once pi-upstream pins a 1.10.0+ catalog revision.
  upstreamVersion = (prev.lib.importJSON "${pi-upstream}/packages/coding-agent/package.json").version;
  upstreamCatalogPin = (prev.lib.importJSON "${pi-upstream}/nix/model-catalog.json").revision;
  needsPublishedCatalog =
    upstreamVersion
    == "1.10.0"
    && upstreamCatalogPin == "sha256-06f4aa900bf508b51715f729198d49f942a0f4e07cfb4b628bf28c00d32b371b";
  publishedPiAiCatalog = prev.fetchurl {
    url = "https://registry.npmjs.org/@earendil-works/pi-ai/-/pi-ai-1.10.0.tgz";
    hash = "sha512-hLqgzg3X5kNHgNAHo38LX/er0U3nDpsoO/bWRpGu79LcHzXv95oN1kuGx3xJBBIOu4TdEWhbZ0os2Bz7DEon8g==";
  };
  # Upstream's offline build already compiles these libraries; only pack its artifacts.
  core = prev.callPackage "${pi-upstream}/nix/package.nix" {
    source = pi-upstream;
    stdenv =
      prev.stdenv
      // {
        mkDerivation = attrs:
          prev.stdenv.mkDerivation (attrs
            // prev.lib.optionalAttrs (attrs.pname == "pi-workspace-packages") (
              assert builtins.length (prev.lib.splitString "pack_package packages/coding-agent coding-agent" attrs.installPhase) == 2;
              assert prev.lib.assertMsg (builtins.all (workspace: builtins.length (prev.lib.splitString "pack_package packages/${workspace} ${workspace}" attrs.installPhase) == 1) ["durable" "chord"]) "Upstream now packs Durable/Chord; retire the corresponding local artifact bridge";
              assert !needsPublishedCatalog || builtins.length (prev.lib.splitString "npm run build:offline" attrs.buildPhase) == 2; {
                buildPhase =
                  if needsPublishedCatalog
                  then
                    prev.lib.replaceStrings ["npm run build:offline"] [
                      ''
                        rm -rf packages/ai/src/providers/data
                        mkdir -p packages/ai/src/providers/data
                        tar -xzf ${publishedPiAiCatalog} --strip-components=4 -C packages/ai/src/providers/data package/dist/providers/data
                        npm run build:offline''
                    ]
                    attrs.buildPhase
                  else attrs.buildPhase;
                installPhase =
                  prev.lib.replaceStrings ["pack_package packages/coding-agent coding-agent"] [
                    ''
                      pack_package packages/coding-agent coding-agent
                      pack_package packages/durable durable
                      pack_package packages/chord chord''
                  ]
                  attrs.installPhase;
              }
            ));
      };
  };
  # Parsing drops Nix string context; restore it from the complete upstream metadata.
  lock = core.npmDeps.packageLock;
  tarball = (builtins.fromJSON (builtins.unsafeDiscardStringContext lock)).packages."node_modules/@earendil-works/pi-coding-agent".resolved;
  workspacePackages = prev.lib.strings.addContextFrom lock (builtins.dirOf (prev.lib.removePrefix "file:" tarball));
in {
  pi-coding-agent = core.overrideAttrs (old: {
    passthru =
      (old.passthru or {})
      // {
        inherit workspacePackages;
        openaiCodexContextWindows = builtins.fromJSON (builtins.readFile ./openai-codex-context.json);
        nodejs = prev.nodejs_22;
      };
    postInstallCheck =
      (old.postInstallCheck or "")
      + ''
        ${prev.nodejs_22}/bin/node ${../../tests/core-schema.mjs} "$out" ${prev.lib.escapeShellArg core.version}
      '';
    postInstall =
      (old.postInstall or "")
      + ''
        # Durable still imports the compiled Chord library even though the CLI no longer does.
        for workspace in durable chord; do
          name="pi-$workspace"
          if [ "$workspace" = chord ]; then name=chord; fi
          target="$out/lib/pi/node_modules/@earendil-works/$name"
          mkdir -p "$target"
          tar -xzf ${workspacePackages}/$workspace.tgz --strip-components=1 -C "$target"
        done
      '';
  });
}
