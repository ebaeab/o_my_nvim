#!/usr/bin/env bash
# Shared helpers for tools/fetch-*.sh — sourced (not executed), so it can
# shift the caller's positional parameters.
#
# Provides:
#   $FORCE   — set to 1 when the script is run with -f (re-execute every
#              step, ignoring saved artifacts)
#   skip()   — artifact-based re-run detection: prints "SKIP: ..." and
#              returns 0 when all artifacts exist and -f was not given,
#              otherwise returns 1 (caller runs the step)
#   dl()     — download with ghfast.top mirror first, direct fallback
#
# Usage at the top of a fetch script, after computing SCRIPT_DIR:
#   . "$SCRIPT_DIR/_common.sh"
# then use the remaining positional args as usual.

# --- -f flag parsing (runs in the caller's shell) ---
FORCE=0
while getopts "f" opt; do
  case "$opt" in
    f) FORCE=1 ;;
    *) echo "usage: ${0##*/} [-f] [args...]" >&2; exit 1 ;;
  esac
done
shift $((OPTIND - 1))

# skip <desc> <artifact...>: all artifacts exist and not forced -> SKIP
skip() {
  local desc="$1" ok=1 a
  shift
  if [ "$FORCE" -eq 0 ]; then
    for a in "$@"; do
      [ -e "$a" ] || ok=0
    done
    if [ "$ok" -eq 1 ]; then
      echo "  SKIP: $desc (artifacts present; -f to redo)"
      return 0
    fi
  fi
  return 1
}

# dl <url> <out>: mirror first, direct fallback
dl() {
  local url="$1" out="$2"
  if curl -fSL --retry 3 --retry-all-errors "https://ghfast.top/$url" -o "$out" 2>/dev/null; then
    return 0
  fi
  curl -fSL --retry 3 --retry-all-errors "$url" -o "$out"
}
