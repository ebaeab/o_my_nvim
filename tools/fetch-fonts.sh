#!/usr/bin/env bash
# Download fonts into data/fonts/:
#   - Sarasa Term SC: CJK terminal font with a few Nerd symbols embedded
#     (10 weights). Sarasa >= 1.0 has NO "Nerd" suffix in the family name.
#   - JetBrainsMono Nerd Font: full Nerd Font icon set (devicons etc.) that
#     Sarasa does NOT cover — configure it as a fallback font.
#
# Idempotent: a font family already present is skipped on re-run; pass -f
# to force a full re-download.
#
# Usage:
#   ./tools/fetch-fonts.sh [-f]
# Requires: curl, 7z (p7zip), python3 (zip extraction).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PACK_DIR="$(dirname "$SCRIPT_DIR")"
OUT_DIR="$PACK_DIR/data/fonts"
SARASA_VERSION="${SARASA_VERSION:-1.0.41}"
NERD_VERSION="${NERD_VERSION:-3.5.1}"
WORK="$(mktemp -d /tmp/fonts-fetch.XXXXXX)"
trap 'rm -rf "$WORK"' EXIT

. "$SCRIPT_DIR/_common.sh"

mkdir -p "$OUT_DIR"

fetch_sarasa() {
  if skip "Sarasa Term SC" "$OUT_DIR/SarasaTermSC-Regular.ttf"; then
    return
  fi
  rm -f "$OUT_DIR"/SarasaTermSC-*.ttf
  local url="https://github.com/be5invis/Sarasa-Gothic/releases/download/v$SARASA_VERSION/SarasaTermSC-TTF-$SARASA_VERSION.7z"
  echo "  fetching SarasaTermSC-TTF-$SARASA_VERSION.7z ..."
  dl "$url" "$WORK/sarasa.7z"
  7z e "$WORK/sarasa.7z" -o"$OUT_DIR" -y >/dev/null
  echo "  sarasa: 10 TTFs"
}

fetch_jetbrainsmono() {
  if skip "JetBrainsMono Nerd Font" "$OUT_DIR/JetBrainsMonoNerdFont-Regular.ttf"; then
    return
  fi
  rm -f "$OUT_DIR"/JetBrainsMonoNerdFont-*.ttf
  local url="https://github.com/ryanoasis/nerd-fonts/releases/download/v$NERD_VERSION/JetBrainsMono.zip"
  echo "  fetching JetBrainsMono.zip (nerd-fonts v$NERD_VERSION) ..."
  dl "$url" "$WORK/jb.zip"
  python3 - "$WORK/jb.zip" "$OUT_DIR" <<'PY'
import sys, zipfile
zf = zipfile.ZipFile(sys.argv[1])
want = ['JetBrainsMonoNerdFont-Regular.ttf', 'JetBrainsMonoNerdFont-Bold.ttf',
        'JetBrainsMonoNerdFont-Italic.ttf', 'JetBrainsMonoNerdFont-BoldItalic.ttf']
for n in want:
    try:
        with open(f"{sys.argv[2]}/{n}", 'wb') as f:
            f.write(zf.read(n))
    except KeyError:
        print(f"  WARN: {n} not in zip", file=sys.stderr)
PY
  echo "  jetbrainsmono: 4 TTFs"
}

fetch_sarasa
fetch_jetbrainsmono
echo "==== FONTS DONE ===="
echo "  fonts: $OUT_DIR ($(ls "$OUT_DIR"/*.ttf | wc -l) TTFs)"
