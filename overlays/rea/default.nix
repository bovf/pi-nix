{}: final: prev: let
  # REA 6.10 verifies Ghidra 12.2; keep the backend and JDK scoped to REA.
  pin = builtins.fromJSON (builtins.readFile ./ghidra.json);
  ghidra = prev.ghidra-bin.overrideAttrs (old: {
    version = pin.version;
    versiondate = pin.versionDate;
    src = prev.fetchurl {inherit (pin) url hash;};
    nativeBuildInputs = old.nativeBuildInputs ++ [prev.unzip prev.bison prev.flex];
    buildInputs = old.buildInputs ++ [prev.zlib];
    meta =
      old.meta
      // {
        platforms = ["x86_64-linux"];
        sourceProvenance = with prev.lib.sourceTypes; [fromSource binaryBytecode];
      };
    # Rebuild the supplied native sources: patching the old ELF crashes at startup.
    buildPhase = ''
      runHook preBuild
      cp -r Ghidra/Features/Decompiler/src/decompile "$TMPDIR/rea-decompiler"
      chmod -R u+w "$TMPDIR/rea-decompiler"
      make -C "$TMPDIR/rea-decompiler/cpp" -j"$NIX_BUILD_CORES" ghidra_opt
      make -C "$TMPDIR/rea-decompiler/cpp" -j"$NIX_BUILD_CORES" sleigh_opt
      cp "$TMPDIR/rea-decompiler/cpp/ghidra_opt" Ghidra/Features/Decompiler/os/linux_x86_64/decompile
      cp "$TMPDIR/rea-decompiler/cpp/sleigh_opt" Ghidra/Features/Decompiler/os/linux_x86_64/sleigh
      runHook postBuild
    '';
  });
in {
  rea = prev.buildNpmPackage rec {
    pname = "rea";
    version = "7.1.0";
    src = prev.fetchurl {
      url = "https://registry.npmjs.org/rea-agents/-/rea-agents-${version}.tgz";
      hash = "sha512-hUVnKHWF5V2E6S8qFzNsCb80Zy4agVynuv1+4ZzHV0Wt8vVZx2M3OESjrOKORLi5fPYysCnWhAoz4mh+obBkFg==";
    };
    nodejs = prev.nodejs_22;
    sourceRoot = "package";
    npmDepsHash = "sha256-Knc3zDzJgMdni70xsHF7YXkhBF5iUdniScX5HFyCSrs=";
    dontNpmBuild = true;
    npmFlags = ["--ignore-scripts" "--omit=dev" "--legacy-peer-deps"];
    nativeBuildInputs = [prev.makeWrapper prev.jq prev.autoPatchelfHook];
    buildInputs = [prev.stdenv.cc.cc.lib];
    postPatch = ''
      ${prev.jq}/bin/jq -f ${../../pkgs/rea/package-filter.jq} package.json > package.json.nix
      mv package.json.nix package.json
      rm -f npm-shrinkwrap.json
      # Resolve only integrity-locked registry dependencies, not upstream's vendor tree.
      rm -rf node_modules
      cp ${../../pkgs/rea/package-lock.json} package-lock.json
    '';
    installPhase = ''
      runHook preInstall
      mkdir -p "$out/lib/rea" "$out/bin" "$out/share/rea"
      cp -r dist bridge scripts skills third_party licenses package.json LICENSE DISCLAIMER.md THIRD_PARTY_NOTICES.md README.md node_modules "$out/lib/rea/"
      cp ${../../pkgs/rea/NOTICE.md} "$out/share/rea/NOTICE.md"
      cp ${../../pkgs/rea/package-lock.json} "$out/share/rea/package-lock.json"
      ln -s "$out/lib/rea/skills" "$out/share/rea/skills"
      substituteInPlace "$out/lib/rea/skills/reverse-engineer-anything/SKILL.md" \
        --replace-fail '# REA' '# REA

      Nix distribution: use the installed `rea` command, never `npx`, global npm,
      setup, update, uninstall or runtime acquisition. Agent registration and skill
      ownership belong to the declarative Home Manager policy. This x86_64-linux
      bundle supplies Ghidra/JDK, Rizin and GNU objdump plus built-in static tools.
      Frida, Android, firmware engines, browsers, capture/signal backends and
      pwntools/pwndbg/GDB are omitted. The full advertised catalog is not proof
      every backend is installed. Never attach, execute targets, access devices,
      capture traffic or relax permissions without separate explicit approval.
      These distribution constraints override acquisition/setup advice below.'
      makeWrapper ${nodejs}/bin/node "$out/bin/rea" \
        --add-flags "$out/lib/rea/scripts/rea.mjs" \
        --prefix PATH : ${prev.lib.makeBinPath [prev.procps prev.util-linux prev.binutils prev.rizin prev.openjdk25 prev.bash]} \
        --set-default GHIDRA_INSTALL_DIR ${ghidra}/lib/ghidra \
        --set-default JAVA_HOME ${prev.openjdk25} \
        --set-default REA_ANALYSIS_PROVIDER ghidra \
        --set-default REA_CLI_RETAINED_EVIDENCE_BYTES 0 \
        --set PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD 1
      # Nix owns installation/configuration; these upstream commands mutate it.
      substituteInPlace "$out/lib/rea/scripts/rea.mjs" \
        --replace-fail 'const entry = builtinArguments?.classifyCliEntrypoint(args, process.env);' 'const command = builtinArguments?.parseCliGlobalArguments(args).command ?? [];
      // Match the builtins with or without the optional leading CLI name.
      const nixCommand = command[0] === "rea" ? command.slice(1) : command;
      if (["setup", "update", "uninstall"].includes(nixCommand[0]) || args.includes("--incur-update-check") || (nixCommand[0] === "mcp" && ["add", "remove"].includes(nixCommand[1]))) {
        process.stderr.write("REA installation and agent configuration are managed by Nix; use the owning flake/policy instead.\\n");
        process.exit(1);
      }
      const entry = builtinArguments?.classifyCliEntrypoint(args, process.env);'
      runHook postInstall
    '';
    doInstallCheck = true;
    installCheckPhase = ''
      runHook preInstallCheck
      export HOME="$TMPDIR/rea-home"
      mkdir -p "$HOME"
      cd "$HOME"
      cp ${../../tests/rea.mjs} ./rea.mjs
      cp ${../../tests/mcp-stdio.mjs} ./mcp-stdio.mjs
      env -i HOME="$HOME" TMPDIR="$TMPDIR" PATH=${prev.lib.makeBinPath [nodejs prev.coreutils prev.bash]} \
        ${nodejs}/bin/node ./rea.mjs "$out"
      env -i HOME="$HOME" TMPDIR="$TMPDIR" PATH=${prev.lib.makeBinPath [nodejs prev.coreutils prev.bash]} \
        ${nodejs}/bin/node ${../../tests/rea-native.mjs} "$out" ${prev.binutils}
      runHook postInstallCheck
    '';
    passthru = {
      inherit nodejs;
      runtimeBackends = [ghidra prev.openjdk25 prev.rizin prev.binutils prev.procps prev.util-linux];
      skillRelativePath = "share/rea/skills/reverse-engineer-anything";
      mcpArgs = ["mcp"];
    };
    meta = {
      description = "Reverse engineering CLI and stdio MCP with free native/static Linux backends";
      homepage = "https://github.com/morluto/rea";
      license = prev.lib.licenses.mit;
      # The selected Ghidra archive supplies only the Linux x86-64 decompiler.
      platforms = ["x86_64-linux"];
      mainProgram = "rea";
    };
  };
}
