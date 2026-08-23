#!/usr/bin/env bash
# Build treesitter parser .so files for the offline pack.
#
# Idempotent: a parser whose .so exists and whose stamp matches the pinned
# grammar revision is skipped on re-run; pass -f to rebuild everything.
# Stamps are .<lang>.rev files next to the .so (rev + compiler); a missing
# stamp with an existing .so is treated as done (pre-stamp builds), so only
# a revision bump or -f triggers a rebuild.
#
# Usage:
#   tools/fetch-parsers.sh [-f] <target> [cc]
#     target  linux          -> data/parsers/linux/        (native x86_64)
#             linux-arm64    -> data/parsers/linux-arm64/  (cross aarch64)
#     cc      optional compiler override, e.g. aarch64-linux-gnu-gcc
#             default: cc (native) or aarch64-linux-gnu-gcc when target=linux-arm64
#
# Requires: tree-sitter CLI (>=0.24), a C/C++ compiler, curl, tar.
# Grammar revisions are pinned by data/nvim-data/site/parser-info/*.revision
# and match the bundled nvim-treesitter plugin.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PACK_DIR="$(dirname "$SCRIPT_DIR")"
TARGET="${1:-linux}"
CC_BIN="${2:-}"
PARSER_INFO="$PACK_DIR/data/nvim-data/site/parser-info"
OUT_DIR="$PACK_DIR/data/parsers/$TARGET"
WORK_DIR="$(mktemp -d /tmp/ts-parsers.XXXXXX)"
trap 'rm -rf "$WORK_DIR"' EXIT
CACHE_DIR="$WORK_DIR/cache"
ABI="15"

LANGS=(bash c cpp css go html javascript json lua markdown markdown_inline python query rust typescript vim vimdoc yaml)

# markdown/markdown_inline come from the same repo; typescript uses a subdir
declare -A LOCATION=( [markdown]="tree-sitter-markdown" [markdown_inline]="tree-sitter-markdown-inline" [typescript]="typescript" )

. "$SCRIPT_DIR/_common.sh"

if [ -z "$CC_BIN" ]; then
  if [ "$TARGET" = "linux-arm64" ]; then
    CC_BIN="aarch64-linux-gnu-gcc"
  else
    CC_BIN="cc"
  fi
fi

command -v tree-sitter >/dev/null || { echo "ERROR: tree-sitter CLI not found"; exit 1; }
command -v "$CC_BIN" >/dev/null || { echo "ERROR: compiler '$CC_BIN' not found"; exit 1; }

mkdir -p "$OUT_DIR" "$CACHE_DIR"

# -f: clear all previous artifacts for this target
if [ "$FORCE" -eq 1 ] && [ -d "$OUT_DIR" ]; then
  rm -rf "$OUT_DIR"
  mkdir -p "$OUT_DIR"
fi

get_url() { # owner repo rev -> prints github tarball URL
  echo "https://github.com/$1/$2/archive/$3.tar.gz"
}

fail=0
built=0
for lang in "${LANGS[@]}"; do
  rev_file="$PARSER_INFO/$lang.revision"
  [ -f "$rev_file" ] || { echo "[SKIP] $lang: no .revision file"; fail=1; continue; }
  rev="$(cat "$rev_file")"
  stamp="$OUT_DIR/.$lang.rev"

  # stamp match: .so exists and (no stamp yet OR stamp == "rev cc")
  if [ "$FORCE" -eq 0 ] && [ -f "$OUT_DIR/$lang.so" ] \
     && { [ ! -f "$stamp" ] || [ "$(cat "$stamp")" = "$rev $CC_BIN" ]; }; then
    echo "[SKIP] $lang (parser @ ${rev:0:8} already built; -f to rebuild)"
    continue
  fi

  # resolve repo owner/name from bundled nvim-treesitter parsers.lua
  entry=$(PACK_DIR="$PACK_DIR" python3 - "$lang" <<'PYEOF'
import os, re, sys
lang = sys.argv[1]
src = open(os.path.join(os.environ["PACK_DIR"], "data/nvim-data/site/pack/core/opt/nvim-treesitter/lua/nvim-treesitter/parsers.lua")).read()
m = re.search(r"\b%s\s*=\s*\{" % re.escape(lang), src)
if not m:
    sys.exit(1)
i = m.end() - 1
depth = 0
while True:
    c = src[i]
    if c == '{': depth += 1
    elif c == '}': depth -= 1
    if depth == 0:
        break
    i += 1
block = src[m.start():i+1]
url = re.search(r"url\s*=\s*['\"]([^'\"]+)", block)
loc = re.search(r"location\s*=\s*['\"]([^'\"]+)", block)
if not url:
    sys.exit(1)
print(url.group(1))
print(loc.group(1) if loc else '')
PYEOF
  ) || { echo "[FAIL] $lang: cannot resolve repo"; fail=1; continue; }

  { read -r owner_repo; read -r subdir; } <<< "$entry" || true
  owner="${owner_repo#https://github.com/}"
  owner="${owner%%/*}"
  repo="${owner_repo##*/}"
  if [ -n "${LOCATION[$lang]:-}" ]; then
    subdir="${LOCATION[$lang]}"
  fi

  tgz="$CACHE_DIR/$owner-$repo-$rev.tar.gz"
  if [ ! -f "$tgz" ]; then
    echo "[DOWNLOAD] $lang ($owner/$repo @ ${rev:0:8})"
    dl "$(get_url "$owner" "$repo" "$rev")" "$tgz" || { echo "[FAIL] $lang: download failed"; fail=1; continue; }
  fi

  src_dir="$WORK_DIR/$lang"
  mkdir -p "$src_dir"
  tar xzf "$tgz" -C "$src_dir" --strip-components=1

  loc=""
  [ -n "$subdir" ] && loc="/$subdir"
  cd "$src_dir$loc"

  if [ ! -f src/grammar.json ]; then
    echo "[SKIP] $lang: no src/grammar.json"
    fail=1
    continue
  fi

  echo "[GENERATE] $lang"
  tree-sitter generate --abi "$ABI" src/grammar.json >/dev/null 2>&1 || { echo "[FAIL] $lang: tree-sitter generate"; fail=1; continue; }

  SRC_FILES="src/parser.c"
  if [ -f src/scanner.c ]; then
    SRC_FILES="$SRC_FILES src/scanner.c"
  fi

  echo "[BUILD] $lang ($CC_BIN)"
  if [ -f src/scanner.cc ]; then
    CXX_BIN="${CC_BIN%gcc}g++"
    "$CXX_BIN" -shared -fPIC -O2 -Isrc -o parser.so src/parser.c src/scanner.cc
  else
    "$CC_BIN" -shared -fPIC -O2 -Isrc -o parser.so $SRC_FILES
  fi

  if [ ! -f parser.so ]; then
    echo "[FAIL] $lang: compile failed"
    fail=1
    continue
  fi

  cp parser.so "$OUT_DIR/$lang.so"
  echo "$rev $CC_BIN" > "$stamp"
  built=$((built + 1))
  echo "[OK] $lang -> $OUT_DIR/$lang.so"
done

echo ""
echo "==== PARSERS DONE ($built/$(( ${#LANGS[@]} )) built) ===="
echo "  target: $TARGET -> $OUT_DIR"
[ "$fail" -ne 0 ] && echo "  (some parsers failed, review messages above)"
exit $fail
