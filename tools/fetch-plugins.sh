#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PACK_DIR="$(dirname "$SCRIPT_DIR")"
LOCK_FILE="$PACK_DIR/config/nvim/nvim-pack-lock.json"
PLUGIN_DIR="$PACK_DIR/data/nvim-data/site/pack/core/opt"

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
  if [ -f "$PLUGIN_DIR/$name/init.lua" ] || [ -d "$PLUGIN_DIR/$name/lua" ]; then
    echo "[$i/$total] $name already downloaded, skipping"
    continue
  fi
  echo "[$i/$total] Fetching $name ($rev)..."
  mkdir -p "$PLUGIN_DIR/$name"
  curl -fSL --retry 3 --retry-all-errors \
    "https://ghfast.top/https://github.com/$owner/$repo/archive/$rev.tar.gz" \
    -o /tmp/plugin.tar.gz
  tar xz -C "$PLUGIN_DIR/$name" -f /tmp/plugin.tar.gz --strip-components=1
  rm -f /tmp/plugin.tar.gz
done < /tmp/_plugins.tsv
rm -f /tmp/_plugins.tsv

echo "==== PLUGINS DONE ===="
echo "  plugins:  $PLUGIN_DIR"