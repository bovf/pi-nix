{
  pkgs,
  core,
  pi-taste-skill,
  pi-cook,
  pi-apple-design,
}: let
  taste = pkgs.lib.getExe pi-taste-skill;
  cook = pkgs.lib.getExe pi-cook;
in
  pkgs.runCommand "pi-visual-skills-tests" {nativeBuildInputs = [core.nodejs pkgs.coreutils];} ''
    export HOME="$TMPDIR/home" PI_OFFLINE=1
    mkdir -p "$HOME" "$TMPDIR/work"
    cd "$TMPDIR/work"
    timeout --kill-after=5s 60s node ${./visual-skills.mjs} ${core} ${pi-taste-skill} ${pi-cook} ${pi-apple-design}

    ${taste} --help | grep -F layout-check
    ${taste} start types --page software > type-pairings.txt
    test -s type-pairings.txt
    if ${taste} gate --hook claude || ${taste} shoot --profile "$HOME" || ${taste} ../installer; then
      echo 'unexpected Taste command accepted' >&2; exit 1
    fi
    printf 'P3\n2 2\n255\n255 0 0 255 0 0\n255 0 0 255 0 0\n' > red.ppm
    printf 'P3\n2 2\n255\n0 0 255 0 0 255\n0 0 255 0 0 255\n' > blue.ppm
    ${cook} --out comparison.png --height 64 --aspect 1:1 red.ppm blue.ppm
    cp comparison.png original.png
    if ${cook} --out comparison.png --height 64 --aspect 1:1 blue.ppm red.ppm; then
      echo 'Cook unexpectedly overwrote a comparison' >&2; exit 1
    fi
    cmp comparison.png original.png
    node -e 'const b = require("node:fs").readFileSync("comparison.png");
      require("node:assert").deepStrictEqual([b.readUInt32BE(16), b.readUInt32BE(20)], [128, 64]);'
    echo 'PASS Taste helper restrictions and real FFmpeg local comparison/no overwrite'
    ${pkgs.lib.optionalString pkgs.stdenv.hostPlatform.isLinux ''
      mkdir site
      printf '%s\n' '<!doctype html><html data-ready="1"><meta name="viewport" content="width=device-width, initial-scale=1"><title>Taste test</title><main>Local fixture</main></html>' > site/index.html
      timeout --kill-after=5s 60s ${taste} shoot --url site/index.html --root site \
        --w 390 --h 128 --out taste.png --no-tiles --wait 0
      node -e 'const b = require("node:fs").readFileSync("taste.png");
        require("node:assert").equal(b.readUInt32BE(16), 390);'
      echo 'PASS managed Chromium captured only the local synthetic page'
    ''}
    touch "$out"
  ''
