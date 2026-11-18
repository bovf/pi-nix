#!/usr/bin/env bash
set -euo pipefail
kit=@KIT@
# Receipts belong to this invocation's project, never an inherited Claude plugin.
unset CLAUDE_PLUGIN_DATA CLAUDE_PLUGIN_ROOT CLAUDE_SESSION_ID
if [ "$#" -eq 0 ]; then
  echo 'Usage: ux-ui-skill-run <script.mjs|script.py> [args...] (or --list)' >&2
  exit 2
fi
allowed() {
  case "$1" in
    _*|*/*|*..*|observe.mjs|pin_version.mjs|import_library.py|build_gemini_extension.mjs|update_homebrew_formula.mjs|screenshot_docs.mjs)
      return 1 ;;
    *.mjs|*.py) test -f "$kit/scripts/$1" ;;
    *) return 1 ;;
  esac
}
if [ "$1" = --list ]; then
  for file in "$kit"/scripts/*.mjs "$kit"/scripts/*.py; do
    name=${file##*/}
    if allowed "$name"; then printf '%s\n' "$name"; fi
  done
  exit 0
fi
script=$1
shift
if ! allowed "$script"; then
  echo 'Unknown, private or maintenance script; no installer/hooks/MCP command is exposed.' >&2
  exit 2
fi
# Upstream's report and SSR renderer write build files beside their own source.
# Keep those writes in a disposable copy, never in the store or a live agent home.
if [ "$script" = accuracy_report.mjs ] || [ "$script" = render_framework_source.mjs ]; then
  if [ "$script" = render_framework_source.mjs ]; then
    args=("$@")
    out=''
    out_count=0
    has_root=false
    for ((i=0; i<${#args[@]}; i++)); do
      if [ "${args[i]}" = --list ]; then exec @NODE@ "$kit/scripts/$script" "$@"; fi
      if [ "${args[i]}" = --out ]; then
        out_count=$((out_count+1))
        if [ "$out_count" -gt 1 ]; then echo 'Specify --out exactly once.' >&2; exit 2; fi
        out=${args[i+1]-}
        case "$out" in ''|--*) echo '--out needs a new directory path.' >&2; exit 2;; esac
      fi
      if [ "${args[i]}" = --root ]; then has_root=true; fi
    done
    if [ -z "$out" ] || [ -e "$out" ] || [ -L "$out" ]; then
      echo 'SSR requires --out naming a NEW output directory; existing paths are never removed.' >&2
      exit 2
    fi
    if [ "$has_root" = false ]; then set -- "$@" --root "$kit"; fi
  fi
  workspace=$(mktemp -d "${TMPDIR:-/tmp}/ux-ui-kit-check.XXXXXXXX")
  trap 'rm -rf "$workspace"' EXIT
  mkdir -p "$workspace/kit" "$workspace/home"
  cp -r "$kit/." "$workspace/kit/"
  chmod -R u+w "$workspace/kit"
  unset CLAUDE_PLUGIN_ROOT CLAUDE_PLUGIN_DATA CLAUDE_PROJECT_DIR CLAUDE_SESSION_ID
  export HOME="$workspace/home" XDG_CONFIG_HOME="$workspace/home/.config"
  export XDG_CACHE_HOME="$workspace/home/.cache" XDG_STATE_HOME="$workspace/home/.local/state"
  export XDG_DATA_HOME="$workspace/home/.local/share"
  if [ "$script" = accuracy_report.mjs ]; then
    cd "$workspace/kit"
    echo 'UX/UI kit self-check: NOT a verdict on your project or installed Claude hooks.'
  fi
  @NODE@ "$workspace/kit/scripts/$script" "$@"
else
  case "$script" in
    *.py) exec @PYTHON@ "$kit/scripts/$script" "$@" ;;
    *.mjs) exec @NODE@ "$kit/scripts/$script" "$@" ;;
  esac
fi
