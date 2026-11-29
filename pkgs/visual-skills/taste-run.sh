#!/usr/bin/env bash
set -euo pipefail

usage() {
  printf '%s\n' 'usage: taste-skill-run <command> [arguments]' \
    'commands: start copy-lint effects gate icons moments perf photos shoot consistency layout-deal layout-check'
}

case ${1-} in
  -h|--help) usage; exit 0 ;;
  start|copy-lint|effects|gate|icons|moments|perf|photos|shoot|consistency)
    script="@kit@/scripts/$1.mjs" ;;
  layout-deal|layout-check)
    script="@kit@/assets/layout/${1#layout-}.mjs" ;;
  *) usage >&2; exit 2 ;;
esac
shift
for arg; do
  case "$arg" in
    --hook|--hook=*|--profile|--profile=*)
      echo 'taste-skill-run: hooks and supplied browser profiles are not supported' >&2
      exit 2 ;;
  esac
done

umask 077
TASTE_SKILL_TMP=$(mktemp -d "${TMPDIR:-/tmp}/taste-skill.XXXXXXXX")
export TASTE_SKILL_TMP TMPDIR="$TASTE_SKILL_TMP"
trap 'rm -rf -- "$TASTE_SKILL_TMP"' EXIT
# Force a fresh browser profile, not the caller's preview/cache directory.
unset NODE_PATH NODE_OPTIONS
@node@ "$script" "$@"
