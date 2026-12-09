{
  prev,
  node,
}: let
  lib = prev.lib;
  runtimeSource = ../../pkgs/badwater-screenshot-browser;
  driver = prev.playwright-driver;
  browsers = driver.selectBrowsers {
    withChromium = true;
    withChromiumHeadlessShell = true;
    withFirefox = false;
    withWebkit = false;
    withFfmpeg = false;
  };
  axe = prev.stdenvNoCC.mkDerivation {
    pname = "badwater-screenshot-axe-core";
    version = "4.14.1";
    src = prev.fetchurl {
      url = "https://registry.npmjs.org/axe-core/-/axe-core-4.14.1.tgz";
      hash = "sha512-FHfa+lmNjQZfJz1q8wKqIDwC6DExcHt/pkjNQb09a3NPjCKg2rhu5qb2S4r76ASyFNNtuFooJpZe37OgudVGtQ==";
    };
    sourceRoot = "package";
    installPhase = ''
      mkdir -p "$out"
      cp axe.min.js LICENSE README.md "$out/"
    '';
    meta.license = lib.licenses.mpl20;
  };
in
  prev.stdenvNoCC.mkDerivation {
    pname = "badwater-screenshot-browser";
    version = "0.1.0";
    dontUnpack = true;
    nativeBuildInputs = [prev.makeWrapper];
    installPhase = ''
      runHook preInstall
      mkdir -p "$out/lib/badwater-screenshot-browser" "$out/bin"
      cp ${runtimeSource}/browser.mjs "$out/lib/badwater-screenshot-browser/browser.mjs"
      cat > "$out/lib/badwater-screenshot-browser/browser-paths.json" <<'JSON'
      ${builtins.toJSON {
        node = "${node}/bin/node";
        bwrap = "${prev.bubblewrap}/bin/bwrap";
        playwright = "${driver}";
        browsers = "${browsers}";
        axe = "${axe}/axe.min.js";
        axeVersion = axe.version;
        fontconfig = prev.makeFontsConf {fontDirectories = [prev.dejavu_fonts];};
      }}
      JSON
      makeWrapper ${node}/bin/node "$out/bin/badwater-screenshot-browser" --add-flags "$out/lib/badwater-screenshot-browser/browser.mjs"
      runHook postInstall
    '';
    doInstallCheck = true;
    installCheckPhase = ''
      export HOME="$TMPDIR/home"
      mkdir -p "$HOME"
      ${node}/bin/node --test ${runtimeSource}/tests/browser-policy.test.mjs ${runtimeSource}/tests/browser-lifecycle.test.mjs
    '';
    passthru = {inherit node driver browsers axe;};
    meta = {
      description = "Finite private Playwright/axe screenshot and accessibility evidence helper";
      license = with lib.licenses; [mit asl20 mpl20];
      platforms = ["x86_64-linux" "aarch64-linux"];
      mainProgram = "badwater-screenshot-browser";
    };
  }
