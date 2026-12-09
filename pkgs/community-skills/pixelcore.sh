#!@bash@
set -eu
case "${1-}" in
  -h|--help|'') printf '%s\n' 'pixelcore {new-project|build-single|selftest|shot|record|ref|refkit|look|node-run|rigid|round|serve|harness} [args]'; exit 0 ;;
  new-project|build-single|selftest|shot|record|ref|refkit|look|node-run|rigid|round|serve|harness) tool=$1; shift ;;
  *) echo 'Unknown PixelCore tool; use pixelcore --help.' >&2; exit 2 ;;
esac
export CHROME=@chrome@ PX_FFMPEG=@ffmpeg@
exec @node@ "@scripts@/$tool.mjs" "$@"
