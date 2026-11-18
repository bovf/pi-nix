{}: final: prev: let
  lib = prev.lib;
  pin = builtins.fromJSON (builtins.readFile ../../pkgs/ux-ui-agent-skills/pin.json);
  names = builtins.fromJSON (builtins.readFile ../../pkgs/ux-ui-agent-skills/skills.json);
  python = prev.python3.withPackages (ps: [ps.pyyaml]);
  node = final.pi-coding-agent.nodejs;
  driver = prev.playwright-driver;
  browsers = driver.selectBrowsers {
    withChromium = true;
    withChromiumHeadlessShell = true;
    withFirefox = false;
    withWebkit = false;
    withFfmpeg = false;
  };
  tools = prev.buildNpmPackage {
    pname = "ux-ui-agent-skills-tools";
    inherit (pin) version npmDepsHash;
    src = prev.fetchFromGitHub {
      owner = "plugin87";
      repo = "ux-ui-agent-skills";
      inherit (pin) rev hash;
    };
    nodejs = node;
    dontNpmBuild = true;
    npmFlags = ["--ignore-scripts" "--omit=dev" "--legacy-peer-deps"];
    PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD = "1";
    nativeBuildInputs = [prev.makeWrapper prev.jq python];
    postPatch = ''
      cp package.json package.json.upstream
      ${prev.jq}/bin/jq -f ${../../pkgs/ux-ui-agent-skills/package-filter.jq} package.json > package.json.nix
      mv package.json.nix package.json
      cp ${../../pkgs/ux-ui-agent-skills/package-lock.json} package-lock.json
    '';
    installPhase = ''
      runHook preInstall
      kit="$out/share/ux-ui-agent-skills/kit"
      mkdir -p "$kit" "$out/bin"
      cp -r . "$kit/"
      mv "$kit/package.json.upstream" "$kit/package.json"
      test ! -e "$kit/node_modules/playwright"
      ln -s ${driver} "$kit/node_modules/playwright"
      chromium=$(PLAYWRIGHT_BROWSERS_PATH=${browsers} ${node}/bin/node --input-type=module -e \
        'import { chromium } from "${driver}/index.mjs"; process.stdout.write(chromium.executablePath());')
      test -x "$chromium"
      ${python}/bin/python ${../../pkgs/ux-ui-agent-skills/prepare.py} "$kit" "$chromium"
      substitute ${../../pkgs/ux-ui-agent-skills/run.sh} "$out/bin/ux-ui-skill-run" \
        --replace-fail '#!/usr/bin/env bash' '#!${prev.bash}/bin/bash' \
        --subst-var-by KIT "$kit" \
        --subst-var-by NODE ${node}/bin/node \
        --subst-var-by PYTHON ${prev.python3}/bin/python3
      chmod +x "$out/bin/ux-ui-skill-run"
      patchShebangs "$out/bin/ux-ui-skill-run"
      wrapProgram "$out/bin/ux-ui-skill-run" \
        --prefix PATH : ${lib.makeBinPath [node prev.python3 prev.coreutils prev.git]} \
        --set PLAYWRIGHT_BROWSERS_PATH ${browsers} \
        --set PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD 1 \
        --set DS_REQUIRE_BROWSER 1 \
        --set PYTHONDONTWRITEBYTECODE 1 \
        --set FONTCONFIG_FILE ${prev.makeFontsConf {fontDirectories = [prev.dejavu_fonts prev.liberation_ttf];}}
      runHook postInstall
    '';
    passthru = {inherit node driver browsers;};
    meta = {
      description = "Scoped, Nix-managed UX/UI kit gate runner and immutable references";
      homepage = "https://github.com/plugin87/ux-ui-agent-skills";
      license = lib.licenses.mit;
      platforms = ["x86_64-linux" "aarch64-linux"];
      mainProgram = "ux-ui-skill-run";
      sourceProvenance = with lib.sourceTypes; [fromSource binaryNativeCode];
    };
  };
in {
  ux-ui-agent-skills = prev.stdenvNoCC.mkDerivation {
    pname = "ux-ui-agent-skills";
    inherit (pin) version;
    dontUnpack = true;
    nativeBuildInputs = [python];
    installPhase = ''
      runHook preInstall
      mkdir -p "$out"
      ${python}/bin/python ${../../pkgs/ux-ui-agent-skills/port.py} \
        ${tools}/share/ux-ui-agent-skills/kit "$out" ${../../pkgs/ux-ui-agent-skills/skills.json}
      cat > "$out/package.json" <<'JSON'
      ${builtins.toJSON {
        name = "ux-ui-agent-skills";
        inherit (pin) version;
        description = "23 portable UX/UI skills for Pi; explicit-only flags preserved";
        license = "MIT";
        pi.skills = ["./skills"];
      }}
      JSON
      cp ${tools}/share/ux-ui-agent-skills/kit/LICENSE "$out/LICENSE"
      cp ${../../pkgs/ux-ui-agent-skills/NOTICE.md} "$out/NOTICE.md"
      runHook postInstall
    '';
    doInstallCheck = true;
    installCheckPhase = ''
      ${python}/bin/python ${../../tests/ux-ui-agent-skills.py} \
        "$out" ${tools} ${../../pkgs/ux-ui-agent-skills/skills.json}
    '';
    passthru = {
      cliPackage = tools;
      skillNames = map (name: "ux-ui-" + name) names;
      inherit pin;
    };
    meta = {
      description = "23 reviewed portable UX/UI Agent Skills adapted for Pi";
      homepage = "https://github.com/plugin87/ux-ui-agent-skills";
      license = lib.licenses.mit;
      platforms = ["x86_64-linux" "aarch64-linux"];
    };
  };
}
