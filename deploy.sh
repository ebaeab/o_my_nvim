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

# Arch-aware binaries: the pack carries x86_64 and arm64 Linux builds in
# apps/linux/<arch>/ — pick the tree matching this machine (parsers and
# clangd below reuse the same LINUX_ARCH).
case "$(uname -m)" in
  x86_64|amd64) LINUX_ARCH="x86_64" ;;
  aarch64|arm64) LINUX_ARCH="arm64" ;;
  *) LINUX_ARCH="" ;;
esac
LINUX_SRC="$PACK_DIR/apps/linux/$LINUX_ARCH"

# nvim needs its whole install tree (bin + lib + share/nvim/runtime) — it
# locates the runtime relative to the real executable path, so a bare binary
# copy fails with missing vim.pack / syntax.vim. Deploy the full tree and
# symlink it into the PATH. If the target already has nvim installed, skip
# the editor install (config/data are still deployed below).
NVIM_ROOT="$HOME/.local/nvim"
echo "[1/8] nvim -> $NVIM_ROOT (full tree, symlinked into $XDG_BIN)"
if command -v nvim >/dev/null 2>&1; then
  echo "  nvim already installed at $(command -v nvim), skipping"
elif [ -d "$LINUX_SRC/nvim" ] && [ -f "$LINUX_SRC/nvim/bin/nvim" ]; then
  rm -rf "$NVIM_ROOT"
  cp -a "$LINUX_SRC/nvim" "$NVIM_ROOT"
  mkdir -p "$XDG_BIN"
  ln -sf "$NVIM_ROOT/bin/nvim" "$XDG_BIN/nvim"
  echo "    nvim tree installed ($NVIM_ROOT), binary linked to $XDG_BIN/nvim"
else
  echo "  WARN: no Linux nvim tree for $LINUX_ARCH in $LINUX_SRC/nvim, skipping"
  echo "        run LINUX_ARCH=$LINUX_ARCH ./tools/fetch-linux.sh (on a networked machine) and re-run this deploy"
fi

echo "[2/8] neovide -> $XDG_BIN/neovide"
if [ -f "$LINUX_SRC/neovide/neovide" ]; then
  cp "$LINUX_SRC/neovide/neovide" "$XDG_BIN/neovide"
  chmod +x "$XDG_BIN/neovide"
else
  echo "  WARN: no Linux neovide binary found for $LINUX_ARCH, skipping"
  echo "        (neovide has no official linux arm64 build; use a terminal nvim)"
fi
mkdir -p "$XDG_CONFIG/neovide"
cp "$PACK_DIR/neovide-config.toml" "$XDG_CONFIG/neovide/config.toml"

echo "[3/8] GNU global -> $XDG_BIN/global"
if [ -f "$LINUX_SRC/global/bin/global" ]; then
  cp "$LINUX_SRC/global/bin/"{global,gtags,gtags-cscope} "$XDG_BIN/" 2>/dev/null || true
  chmod +x "$XDG_BIN/global" "$XDG_BIN/gtags" "$XDG_BIN/gtags-cscope" 2>/dev/null || true
else
  echo "  WARN: no Linux global found for $LINUX_ARCH, skipping (install via apt: sudo apt install global)"
fi

echo "[4/8] nvim config -> $XDG_CONFIG/nvim"
copy_tree "$PACK_DIR/config/nvim" "$XDG_CONFIG/nvim"

echo "[5/8] nvim-data -> $XDG_DATA/nvim"
mkdir -p "$XDG_DATA/nvim"
cp -a "$PACK_DIR/data/nvim-data/." "$XDG_DATA/nvim/"

echo "[6/8] treesitter parsers ($LINUX_ARCH) -> $XDG_DATA/nvim/site/parser"
PARSER_ARCH="linux"
[ "$LINUX_ARCH" = "arm64" ] && PARSER_ARCH="linux-arm64"
if [ -n "$LINUX_ARCH" ] && [ -d "$PACK_DIR/data/parsers/$PARSER_ARCH" ]; then
  mkdir -p "$XDG_DATA/nvim/site/parser"
  cp -a "$PACK_DIR/data/parsers/$PARSER_ARCH/." "$XDG_DATA/nvim/site/parser/"
  echo "  installed $(ls "$PACK_DIR/data/parsers/$PARSER_ARCH" | wc -l) parsers ($PARSER_ARCH)"
else
  echo "  WARN: no $PARSER_ARCH treesitter parsers found, skipping"
fi

# clangd is per-architecture: x86_64 uses the shared clang 22 headers,
# arm64 bundles its own clang 19 headers from the LLVM tarball.
echo "[7/8] clangd ($LINUX_ARCH) -> $XDG_DATA/nvim/mason/bin + mason/lib"
case "$LINUX_ARCH" in
  x86_64)
    CLANGD_BIN="$PACK_DIR/data/clangd/linux-x86_64/clangd"
    CLANGD_LIB_SRC="$PACK_DIR/data/clangd/lib/clang/22" ;;
  arm64)
    CLANGD_BIN="$PACK_DIR/data/clangd/linux-arm64/clangd"
    CLANGD_LIB_SRC="$PACK_DIR/data/clangd/linux-arm64/lib/clang/$(ls "$PACK_DIR/data/clangd/linux-arm64/lib/clang" 2>/dev/null | head -1)" ;;
  *) CLANGD_BIN="" ;;
esac
if [ -n "$CLANGD_BIN" ] && [ -f "$CLANGD_BIN" ]; then
  MASON_BIN="$XDG_DATA/nvim/mason/bin"
  mkdir -p "$MASON_BIN"
  rm -f "$MASON_BIN/clangd"   # drop stale clangd from older deploys
  cp "$CLANGD_BIN" "$MASON_BIN/clangd"
  chmod +x "$MASON_BIN/clangd"
  if [ -n "$CLANGD_LIB_SRC" ] && [ -d "$CLANGD_LIB_SRC" ]; then
    mkdir -p "$XDG_DATA/nvim/mason/lib/clang"
    cp -a "$CLANGD_LIB_SRC" "$XDG_DATA/nvim/mason/lib/clang/"
  fi
  echo "    clangd installed ($LINUX_ARCH)"
else
  echo "  WARN: no clangd binary for $LINUX_ARCH, C/C++ LSP unavailable"
fi

# Fonts: Sarasa Term SC (embeds Nerd Font icons) — needed by neovide,
# lualine/nvim-tree/telescope/blink icons, and terminal emulators.
echo "[8/8] fonts -> $XDG_DATA/fonts"
if ls "$PACK_DIR/data/fonts"/*.ttf >/dev/null 2>&1; then
  mkdir -p "$XDG_DATA/fonts"
  cp -a "$PACK_DIR/data/fonts/." "$XDG_DATA/fonts/"
  if command -v fc-cache >/dev/null 2>&1; then
    fc-cache -f "$XDG_DATA/fonts" >/dev/null 2>&1 || fc-cache -f >/dev/null 2>&1 || true
  fi
  echo "    fonts installed ($(ls "$PACK_DIR/data/fonts"/*.ttf | wc -l) TTFs)"
else
  echo "  WARN: no fonts in data/fonts, skipping (icons will render as boxes)"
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
