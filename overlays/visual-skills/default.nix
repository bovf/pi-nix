{
  taste-skill,
  cook,
}: final: prev: let
  lib = prev.lib;
  node = final.pi-coding-agent.nodejs;
  python = prev.python3.withPackages (ps: [ps.pyyaml]);
  tasteSource = "${taste-skill}/skills/taste-skill";
  tasteVersion = builtins.match ".*tasteskill ([0-9]+[.][0-9]+[.][0-9]+),.*" (builtins.readFile "${tasteSource}/SKILL.md");
  driver = prev.playwright-driver;
  browsers = driver.selectBrowsers {
    withChromium = true;
    withChromiumHeadlessShell = false;
    withFirefox = false;
    withWebkit = false;
    withFfmpeg = false;
  };
  mkSkill = {
    pname,
    version,
    skill,
    src,
    repo,
    mainProgram,
    install,
  }:
    prev.runCommand "${pname}-${version}" {
      inherit pname version;
      nativeBuildInputs = [python prev.makeWrapper];
      passthru = {
        sourceRev = src.rev;
        skillNames = [skill];
      };
      meta = {
        description = "Explicit-only ${skill} skill and helpers for Pi";
        homepage = "https://github.com/Leonxlnx/${repo}";
        inherit mainProgram;
        license = lib.licenses.mit;
        platforms = ["x86_64-linux" "aarch64-linux" "aarch64-darwin"];
      };
    } ''
      kit="$out/skills/${skill}"
      mkdir -p "$kit" "$out/bin"
      ${install}
      python ${../../pkgs/visual-skills/port.py} "$kit/SKILL.md" ${lib.escapeShellArg skill}
      cp ${src}/LICENSE "$out/LICENSE"
      cat > "$out/package.json" <<'JSON'
      ${builtins.toJSON {
        name = pname;
        inherit version;
        type = "module";
        license = "MIT";
        pi.skills = ["./skills"];
      }}
      JSON
    '';
in {
  pi-taste-skill = mkSkill {
    pname = "pi-taste-skill";
    version = assert tasteVersion != null; builtins.head tasteVersion;
    skill = "design-taste-frontend";
    src = taste-skill;
    repo = "taste-skill";
    mainProgram = "taste-skill-run";
    install = ''
      cp -r ${tasteSource}/{SKILL.md,assets,library,references,scripts} "$kit/"
      chmod u+w "$kit/SKILL.md" "$kit/scripts" "$kit/scripts/shoot.mjs"
      # Idle headless pages can stop producing animation frames. Keep a bounded settle;
      # the CDP capture must still complete and write its real screenshot.
      substituteInPlace "$kit/scripts/shoot.mjs" \
        --replace-fail 'return new Promise(r => requestAnimationFrame(() => requestAnimationFrame(() => r(1))));' \
          'return new Promise(r => { const timer = setTimeout(() => r(1), 800); requestAnimationFrame(() => requestAnimationFrame(() => { clearTimeout(timer); r(1); })); });'
      chrome=$(PLAYWRIGHT_BROWSERS_PATH=${browsers} ${node}/bin/node --input-type=module -e \
        'import { chromium } from "${driver}/index.mjs"; process.stdout.write(chromium.executablePath());')
      test -x "$chrome"
      substitute ${../../pkgs/visual-skills/taste-run.sh} "$out/bin/taste-skill-run" \
        --replace-fail '#!/usr/bin/env bash' '#!${prev.bash}/bin/bash' \
        --subst-var-by kit "$kit" --subst-var-by node ${node}/bin/node
      chmod +x "$out/bin/taste-skill-run"
      wrapProgram "$out/bin/taste-skill-run" \
        --prefix PATH : ${lib.makeBinPath [prev.coreutils prev.ffmpeg node]} \
        --set CHROME_PATH "$chrome" \
        --set PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD 1
    '';
  };
  pi-cook = mkSkill {
    pname = "pi-cook";
    version = "0.0.0-${lib.substring 0 8 cook.lastModifiedDate}.g${lib.substring 0 12 cook.rev}";
    skill = "cook";
    src = cook;
    repo = "cook";
    mainProgram = "cook-side-by-side";
    install = ''
      cp -r ${cook}/{SKILL.md,references,scripts,templates} "$kit/"
      chmod u+w "$kit/SKILL.md" "$kit/scripts" "$kit/scripts/side-by-side.mjs"
      patch --directory "$kit" --fuzz=0 --batch -p1 < ${../../pkgs/visual-skills/cook-local-output.patch}
      makeWrapper ${node}/bin/node "$out/bin/cook-side-by-side" \
        --add-flags "$kit/scripts/side-by-side.mjs" \
        --prefix PATH : ${lib.makeBinPath [prev.ffmpeg]} \
        --unset NODE_PATH --unset NODE_OPTIONS
    '';
  };
}
