{
  lib,
  stdenvNoCC,
  python3,
  makeWrapper,
  ffmpeg,
  bubblewrap,
  util-linux,
  bash,
  writeText,
}: let
  defaults = writeText "badwater-craft-mcp-defaults.json" (builtins.toJSON {
    bubblewrap = lib.getExe bubblewrap;
    bash = lib.getExe bash;
    mount = "${util-linux}/bin/mount";
    setpriv = "${util-linux}/bin/setpriv";
    toolPath = lib.makeBinPath [ffmpeg bash];
  });
in
  stdenvNoCC.mkDerivation {
    pname = "badwater-craft-mcp";
    version = "0.1.0";
    dontUnpack = true;
    dontBuild = true;
    nativeBuildInputs = [makeWrapper];
    installPhase = ''
      mkdir -p "$out/lib/badwater-craft-mcp" "$out/bin"
      install -m644 ${./craft_mcp.py} "$out/lib/badwater-craft-mcp/craft_mcp.py"
      install -m644 ${./sandbox.py} "$out/lib/badwater-craft-mcp/sandbox.py"
      makeWrapper ${python3}/bin/python3 "$out/bin/badwater-craft-mcp" \
        --add-flags "$out/lib/badwater-craft-mcp/craft_mcp.py" \
        --set BADWATER_CRAFT_DEFAULTS ${defaults} \
        --set PYTHONDONTWRITEBYTECODE 1
    '';
    passthru = {
      inherit defaults;
      supportsFigCraft = true;
    };
    doInstallCheck = true;
    installCheckPhase = ''
      PYTHONPYCACHEPREFIX="$TMPDIR/bytecode" ${python3}/bin/python3 -m compileall -q "$out/lib/badwater-craft-mcp"
      PYTHONPATH="$out/lib/badwater-craft-mcp" PYTHONDONTWRITEBYTECODE=1 ${python3}/bin/python3 ${./test_craft_mcp.py} ${defaults}
    '';
    meta = {
      description = "Private filesystem/network launcher for verified native Craft stdio MCP";
      mainProgram = "badwater-craft-mcp";
      license = lib.licenses.mit;
      platforms = lib.platforms.linux;
    };
  }
