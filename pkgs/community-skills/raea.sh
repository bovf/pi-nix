#!@bash@
set -euo pipefail
export RAEA_HOME=@out@/share/raea RAEA_OFFLINE=1
export PATH="@ffmpeg@/bin:${PATH:-}"
case "${1-}" in
  --version|-V|--help|-h|help|skill|init) exec @out@/libexec/raea/raea "$@" ;;
esac
# v0.1.17's bundler copies the mode of its SDK sources, then opens those
# copies for rewriting. Keep the Nix store immutable and never chmod a project.
tmp=$(@core@/bin/mktemp -d "${TMPDIR:-/tmp}/raea-nix.XXXXXXXX")
trap '@core@/bin/rm -rf -- "$tmp"' EXIT
@core@/bin/mkdir "$tmp/home" "$tmp/work"
for item in "$RAEA_HOME"/*; do
  [[ ${item##*/} == sdk ]] || @core@/bin/ln -s "$item" "$tmp/home/"
done
@tar@ -C "$RAEA_HOME" --exclude='sdk/react/js/node_modules' -cf - sdk | @tar@ -C "$tmp/home" --no-same-owner -xf -
@core@/bin/chmod -R u+w "$tmp/home/sdk"
@core@/bin/ln -s "$RAEA_HOME/sdk/react/js/node_modules" "$tmp/home/sdk/react/js/node_modules"
export RAEA_HOME="$tmp/home" TMPDIR="$tmp/work"
@out@/libexec/raea/raea "$@"
