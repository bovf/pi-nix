{}: final: prev: let
  inherit (prev) lib;
  pins = builtins.fromJSON (builtins.readFile ../../pkgs/community-skills/pins.json);
  source = name: let
    pin = pins.${name};
  in
    prev.fetchzip {
      url = "https://codeload.github.com/${pin.repo}/tar.gz/${pin.rev}";
      inherit (pin) hash;
      extension = "tar.gz";
    };
  python = prev.python3.withPackages (ps: [ps.pyyaml]);
  node = final.pi-coding-agent.nodejs;
  browsers = prev.playwright-driver.selectBrowsers {
    withChromium = true;
    withChromiumHeadlessShell = true;
    withFirefox = false;
    withWebkit = false;
    withFfmpeg = false;
  };
  antislopPython = prev.python3.withPackages (ps: [ps.pillow ps.numpy ps.scipy ps.playwright]);
  pkg = {
    name,
    names ? [name],
    install,
    cli ? null,
    license ? lib.licenses.mit,
    platforms ? ["x86_64-linux" "aarch64-linux" "aarch64-darwin"],
  }: let
    pin = pins.${name};
  in
    prev.runCommand "pi-${name}-${pin.version}" {
      pname = "pi-${name}";
      inherit (pin) version;
      nativeBuildInputs = [python prev.makeWrapper];
      passthru =
        {
          skillNames = names;
          sourceRev = pin.rev;
        }
        // lib.optionalAttrs (cli != null) {
          cliPackage = cli;
          piHomePackages = [cli];
        };
      meta = {
        inherit license platforms;
        homepage = "https://github.com/${pin.repo}";
      };
    } ''
      mkdir -p "$out/skills"
      cp ${source name}/LICENSE "$out/LICENSE"
      ${install}
      chmod -R u+w "$out/skills"
      python ${../../pkgs/community-skills/port.py} "$out" ${lib.escapeShellArg name} ${lib.escapeShellArgs names}
    '';
  charlesSelection = ../../pkgs/community-skills/charles-skills.json;
  copySkills = name: names: lib.concatMapStringsSep "\n" (s: ''cp -R ${source name}/skills/${s} "$out/skills/"'') names + "\n";
  anti = ["antislop" "antislop-code" "antislop-copywriting" "antislop-human" "antislop-layoutmobile" "antislop-pixel" "antislop-ui"];
  human = ["build-iterated-agentic-loop" "design-control-loop" "improve-claude-md" "narrow-react-prop-types" "rpi" "show-me" "visual-pr"];
  spec = prev.spec-kit.overridePythonAttrs (old: {
    version = pins.spec-kit.version;
    src = source "spec-kit";
    dependencies = lib.unique (old.dependencies ++ (with prev.python3Packages; [mcp pydantic lark]));
    meta = old.meta // {changelog = "https://github.com/github/spec-kit/releases/tag/${pins.spec-kit.ref}";};
  });
  fsl = {
    shortName = "FSL-1.1-ALv2";
    fullName = "Functional Source License 1.1, ALv2 Future License";
    free = false;
    url = "https://fsl.software/";
  };
  raea = import ./raea.nix {
    pkgs = prev;
    src = source "raea";
    pin = pins.raea;
    license = fsl;
  };
  sculta = prev.rustPlatform.buildRustPackage {
    pname = "sculta";
    inherit (pins.sculta) version;
    src = source "sculta";
    cargoHash = "sha256-igUGUuTde9lFLZKsaK0gn76h42FuegEM1kRfr6RZAgE=";
    cargoBuildFlags = ["-p" "sculta-cli"];
    cargoTestFlags = ["-p" "sculta-cli" "-p" "sculta-lang"];
    postInstall = ''install -Dm644 LICENSE "$out/share/doc/sculta/LICENSE"'';
    meta = {
      license = lib.licenses.gpl3Plus;
      mainProgram = "sculta";
      platforms = ["x86_64-linux"];
    };
  };
  pixel = prev.runCommand "pixelcore-cli-${pins.pixelcore.version}" {} ''
    mkdir -p "$out/bin"
    chrome=$(PLAYWRIGHT_BROWSERS_PATH=${browsers} ${node}/bin/node --input-type=module -e 'import {chromium} from "${prev.playwright-driver}/index.mjs"; console.log(chromium.executablePath());')
    test -x "$chrome"
    substitute ${../../pkgs/community-skills/pixelcore.sh} "$out/bin/pixelcore" \
      --replace-fail @bash@ ${prev.bash}/bin/bash --replace-fail @node@ ${node}/bin/node \
      --replace-fail @scripts@ ${source "pixelcore"}/skills/pixelcore/scripts \
      --replace-fail @chrome@ "$chrome" --replace-fail @ffmpeg@ ${prev.ffmpeg}/bin/ffmpeg
    chmod +x "$out/bin/pixelcore"
  '';
in
  {
    pi-charles-skills =
      prev.runCommand "pi-charles-skills-${pins.charles-skills.version}" {
        pname = "pi-charles-skills";
        inherit (pins.charles-skills) version;
        nativeBuildInputs = [python];
        allowedReferences = [];
        passthru = {
          sourceRev = pins.charles-skills.rev;
          skillNames = map baseNameOf (builtins.fromJSON (builtins.readFile charlesSelection));
        };
        meta = {
          description = "Explicit Charles design, editing and review skills for Pi";
          homepage = "https://github.com/lemonface0309/charles-skills";
          license = with lib.licenses; [mit cc-by-40 asl20 ofl];
          platforms = lib.platforms.unix;
        };
      } ''
        python ${../../pkgs/community-skills/prepare-charles.py} ${source "charles-skills"} ${charlesSelection} "$out"
      '';
    pi-i-have-adhd = pkg {
      name = "i-have-adhd";
      install =
        copySkills "i-have-adhd" ["i-have-adhd"]
        + ''
          mkdir -p "$out/extensions"
          cp ${source "i-have-adhd"}/extensions/{i-have-adhd,context-compat}.ts "$out/extensions/"
        '';
    };
    pi-spec-kit = pkg {
      name = "spec-kit";
      cli = spec;
      install = ''cp -R ${../../pkgs/community-skills/spec-kit} "$out/skills/spec-kit"'';
    };
    pi-unslop-anything = pkg {
      name = "unslop-anything";
      install =
        copySkills "unslop-anything" ["unslop-anything"]
        + ''
          mkdir -p "$out/bin"
          for tool in detect record; do
            makeWrapper ${node}/bin/node "$out/bin/unslop-$tool" --add-flags "$out/skills/unslop-anything/scripts/$tool.js"
          done
        '';
    };
    pi-anti-slop = pkg {
      name = "anti-slop";
      names = anti;
      install =
        copySkills "anti-slop" anti
        + ''
          mkdir -p "$out/bin"
          for tool in capture diff doctor freeze gate measure record render shots spec; do
            test -f "$out/skills/antislop-pixel/scripts/$tool.py"
            makeWrapper ${antislopPython}/bin/python3 "$out/bin/antislop-pixel-$tool" \
              --add-flags "$out/skills/antislop-pixel/scripts/$tool.py" \
              --set PLAYWRIGHT_BROWSERS_PATH ${browsers} --set PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD 1 \
              --set PYTHONNOUSERSITE 1 --set PYTHONDONTWRITEBYTECODE 1 --unset PYTHONPATH --prefix PATH : ${prev.ffmpeg}/bin
          done
        '';
    };
    pi-humanlayer-skills = pkg {
      name = "humanlayer-skills";
      names = human;
      install = lib.concatMapStringsSep "\n" (s: ''cp -R ${source "humanlayer-skills"}/plugins/${s}/skills/${s} "$out/skills/"'') human;
    };
  }
  // lib.optionalAttrs (prev.stdenv.hostPlatform.system == "x86_64-linux") {
    pi-pixelcore = pkg {
      name = "pixelcore";
      cli = pixel;
      platforms = ["x86_64-linux"];
      install = copySkills "pixelcore" ["pixelcore"];
    };
    pi-sculta = pkg {
      name = "sculta";
      cli = sculta;
      platforms = ["x86_64-linux"];
      license = lib.licenses.gpl3Plus;
      install = ''mkdir -p "$out/skills/sculta"; cp ${source "sculta"}/SKILL.md "$out/skills/sculta/"'';
    };
    pi-raea = pkg {
      name = "raea";
      cli = raea;
      platforms = ["x86_64-linux"];
      license = fsl;
      install = ''
        cp -r ${raea}/share/raea/skills/raea "$out/skills/"
        cp ${source "raea"}/NOTICE "$out/NOTICE"
        mkdir -p "$out/nix-support"; touch "$out/nix-support/badwater-local-only"
      '';
    };
  }
