#!/usr/bin/env bash
set -euo pipefail

PACK_DIR="$(cd "$(dirname "$0")" && pwd)"
XDG_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
XDG_DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
XDG_STATE="${XDG_STATE_HOME:-$HOME/.local/state}"
XDG_BIN="${XDG_DATA_HOME:-$HOME/.local}/bin"

copy_tree() {
  local src="$1" dst="$2"
  [ -d "$src" ] || { echo "Source missing: $src"; exit 1; }
  mkdir -p "$(dirname "$dst")"
  cp -a "$src" "$dst"
}

mkdir -p "$XDG_BIN"

echo "[1/6] nvim -> $XDG_BIN/nvim"
if command -v nvim >/dev/null 2>&1; then
  echo "  nvim already installed at $(command -v nvim), skipping"
elif [ -f "$PACK_DIR/apps/linux/nvim/bin/nvim" ]; then
  mkdir -p "$XDG_BIN"
  cp "$PACK_DIR/apps/linux/nvim/bin/nvim" "$XDG_BIN/nvim"
  chmod +x "$XDG_BIN/nvim"
else
  echo "  WARN: no Linux nvim binary found in apps/linux/nvim, skipping"
  echo "        run ./tools/fetch-linux.sh first (on a networked machine) and re-run this deploy"
fi

echo "[2/6] neovide -> $XDG_BIN/neovide"
if [ -f "$PACK_DIR/apps/linux/neovide/neovide" ]; then
  cp "$PACK_DIR/apps/linux/neovide/neovide" "$XDG_BIN/neovide"
  chmod +x "$XDG_BIN/neovide"
else
  echo "  WARN: no Linux neovide binary found, skipping"
fi
mkdir -p "$XDG_CONFIG/neovide"
cp "$PACK_DIR/neovide-config.toml" "$XDG_CONFIG/neovide/config.toml"

echo "[3/6] GNU global -> $XDG_BIN/global"
if [ -f "$PACK_DIR/apps/linux/global/bin/global" ]; then
  cp "$PACK_DIR/apps/linux/global/bin/"{global,gtags,gtags-cscope} "$XDG_BIN/" 2>/dev/null || true
  chmod +x "$XDG_BIN/global" "$XDG_BIN/gtags" "$XDG_BIN/gtags-cscope" 2>/dev/null || true
else
  echo "  WARN: no Linux global found, skipping (install via apt: sudo apt install global)"
fi

echo "[4/6] nvim config -> $XDG_CONFIG/nvim"
copy_tree "$PACK_DIR/config/nvim" "$XDG_CONFIG/nvim"

echo "[5/6] nvim-data -> $XDG_DATA/nvim"
mkdir -p "$XDG_DATA/nvim"
cp -a "$PACK_DIR/data/nvim-data/." "$XDG_DATA/nvim/"

echo "[6/6] treesitter parsers (linux) -> $XDG_DATA/nvim/site/parser"
MACHINE="$(uname -m)"
case "$MACHINE" in
  x86_64|amd64) PARSER_ARCH="linux" ;;
  aarch64|arm64) PARSER_ARCH="linux-arm64" ;;
  *) PARSER_ARCH="" ;;
esac
if [ -n "$PARSER_ARCH" ] && [ -d "$PACK_DIR/data/parsers/$PARSER_ARCH" ]; then
  mkdir -p "$XDG_DATA/nvim/site/parser"
  cp -a "$PACK_DIR/data/parsers/$PARSER_ARCH/." "$XDG_DATA/nvim/site/parser/"
  echo "  installed $(ls "$PACK_DIR/data/parsers/$PARSER_ARCH" | wc -l) parsers ($PARSER_ARCH)"
else
  echo "  WARN: no $PARSER_ARCH treesitter parsers found, skipping"
fi

# Strip treesitter install block (offline-safe)
echo "[+] Strip treesitter parser download block (offline-safe)"
TS="$XDG_CONFIG/nvim/lua/config/treesitter.lua"
if [ -f "$TS" ]; then
  if grep -q 'require.*install.*parsers' "$TS"; then
    sed -i '/^local parsers = {/,/^}$/d; /require.*install.*parsers.*:wait/d' "$TS"
    echo "    treesitter.lua: install block removed"
  else
    echo "    treesitter.lua: no install block found (already offline-safe)"
  fi
fi

# Add bin dirs to PATH
echo "[+] Ensure bin dirs in PATH"
Bashrc="$HOME/.bashrc"
PathLine="export PATH=\"$XDG_BIN:\$PATH\""
if [ ! -f "$Bashrc" ] || ! grep -qF "$XDG_BIN" "$Bashrc" 2>/dev/null; then
  echo "" >> "$Bashrc"
  echo "# offline-pack nvim bin" >> "$Bashrc"
  echo "$PathLine" >> "$Bashrc"
  echo "    PATH updated in $Bashrc (restart terminal to take effect)"
else
  echo "    PATH already configured"
fi

echo ""
echo "==== DEPLOY DONE ===="
echo "Open a NEW terminal, then run:"
echo "  nvim --headless +qa"
echo "  neovide"
