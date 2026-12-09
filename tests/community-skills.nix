{
  pkgs,
  core,
  packages,
}: let
  common = with packages; [pi-i-have-adhd pi-spec-kit pi-unslop-anything pi-anti-slop pi-humanlayer-skills];
  desktop = pkgs.stdenv.hostPlatform.system == "x86_64-linux";
  creative = with packages; [pi-raea pi-pixelcore pi-sculta];
  probe = list: "${core.nodejs}/bin/node ${./community-skills.mjs} ${core} ${pkgs.lib.concatStringsSep " " (map toString list)}";
in
  pkgs.runCommand "pi-community-skills-tests" {
    nativeBuildInputs = [core pkgs.git pkgs.coreutils pkgs.jq];
  } ''
    export HOME="$TMPDIR/home" XDG_CONFIG_HOME="$TMPDIR/config" PI_OFFLINE=1 GIT_CONFIG_NOSYSTEM=1 CI=1
    mkdir -p "$HOME" "$TMPDIR/work"; cd "$TMPDIR/work"
    ${probe common}
    ${packages.pi-spec-kit.cliPackage}/bin/specify init sample --non-interactive --integration pi --script sh
    test -d sample/.specify
    test -n "$(find sample/.pi/prompts -name '*.md' -print -quit)"
    test ! -e "$HOME/.pi/agent/prompts"
    ${packages.pi-unslop-anything}/bin/unslop-detect --list-rules > rules
    test -s rules
    ${packages.pi-anti-slop}/bin/antislop-pixel-doctor
    ${pkgs.lib.optionalString desktop ''
      ${probe (common ++ creative)}
      printf 'sample = box(2, 3, 4)\n' | ${packages.pi-sculta.cliPackage}/bin/sculta eval --strict --scene --out "$PWD/sample.stl"
      test -s sample.stl
      ${packages.pi-raea.cliPackage}/bin/raea skill --reference sdk > sdk.md
      test -s sdk.md
      test -e ${packages.pi-raea.cliPackage}/nix-support/badwater-local-only
      mkdir "$TMPDIR/composition" "$TMPDIR/raea-runtime"
      chmod 700 "$TMPDIR/raea-runtime"
      cat > "$TMPDIR/composition/sample.tsx" <<'TSX'
      import { AbsoluteFill, Composition, registerRoot } from "raea";
      const Swatch = () => <AbsoluteFill style={{backgroundColor:"#31aa72"}} />;
      registerRoot(() => <Composition id="Swatch" component={Swatch} width={64} height={48} fps={12} durationInFrames={2} />);
      TSX
      (cd "$TMPDIR/composition"
        export XDG_RUNTIME_DIR="$TMPDIR/raea-runtime" FONTCONFIG_FILE=${pkgs.makeFontsConf {fontDirectories = [pkgs.dejavu_fonts];}}
        export VK_DRIVER_FILES=$(printf '%s' ${pkgs.mesa.drivers}/share/vulkan/icd.d/lvp_icd.*.json)
        test -f "$VK_DRIVER_FILES"
        ${packages.pi-raea.cliPackage}/bin/raea render sample.tsx --frame 0 -o sample.png
        rgb=$(${pkgs.ffmpeg}/bin/ffmpeg -v error -i sample.png -vf crop=1:1:32:24 -f rawvideo -pix_fmt rgb24 - | od -An -t u1 | xargs)
        test "$rgb" = '49 170 114'
      )
      ${packages.pi-pixelcore.cliPackage}/bin/pixelcore selftest --gpu swiftshader --out "$TMPDIR/px"
    ''}
    touch "$out"
  ''
