#!/usr/bin/env bash
# Download the plugins pinned by config/nvim/nvim-pack-lock.json into
# data/nvim-data/site/pack/core/opt/.
#
# Idempotent: a plugin already present (init.lua or lua/) is skipped on
# re-run; pass -f to force a full re-download of every plugin.
#
# Usage:
#   ./tools/fetch-plugins.sh [-f]
# Requires: curl, tar, python3.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PACK_DIR="$(dirname "$SCRIPT_DIR")"
LOCK_FILE="$PACK_DIR/config/nvim/nvim-pack-lock.json"
PLUGIN_DIR="$PACK_DIR/data/nvim-data/site/pack/core/opt"

. "$SCRIPT_DIR/_common.sh"

WORK="$(mktemp -d /tmp/plugins-fetch.XXXXXX)"
trap 'rm -rf "$WORK"' EXIT

[ -f "$LOCK_FILE" ] || { echo "Lock file missing: $LOCK_FILE"; exit 1; }

cd "$SCRIPT_DIR"
python3 - "$LOCK_FILE" <<'EOF' > /tmp/_plugins.tsv
import json, sys
lock = json.load(open(sys.argv[1]))
for name, info in lock['plugins'].items():
    owner, repo = info['src'].replace('https://github.com/', '').split('/')
    print(f"{name}\t{owner}\t{repo}\t{info['rev']}")
EOF

mkdir -p "$PLUGIN_DIR"
total=$(wc -l < /tmp/_plugins.tsv)
i=0
while IFS=$'\t' read -r name owner repo rev; do
  i=$((i + 1))
  if [ "$FORCE" -eq 0 ] && { [ -f "$PLUGIN_DIR/$name/init.lua" ] || [ -d "$PLUGIN_DIR/$name/lua" ]; }; then
    echo "[$i/$total] SKIP: $name (already downloaded; -f to redo)"
    continue
  fi
  echo "[$i/$total] Fetching $name ($rev)..."
  rm -rf "$PLUGIN_DIR/$name"
  mkdir -p "$PLUGIN_DIR/$name"
  dl "https://github.com/$owner/$repo/archive/$rev.tar.gz" "$WORK/plugin.tar.gz"
  tar xz -C "$PLUGIN_DIR/$name" -f "$WORK/plugin.tar.gz" --strip-components=1
  rm -f "$WORK/plugin.tar.gz"
done < /tmp/_plugins.tsv
rm -f /tmp/_plugins.tsv

echo "==== PLUGINS DONE ===="
echo "  plugins:  $PLUGIN_DIR"
