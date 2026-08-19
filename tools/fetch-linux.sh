#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PACK_DIR="$(dirname "$SCRIPT_DIR")"
LINUX_DIR="$PACK_DIR/apps/linux"

# --- Neovim ---
NVIM_VERSION="${NVIM_VERSION:-stable}"
echo "[1/3] Fetching neovim ($NVIM_VERSION)..."
curl -fSL "https://github.com/neovim/neovim/releases/download/$NVIM_VERSION/nvim-linux-x86_64.tar.gz" \
  | tar xz -C "$LINUX_DIR/nvim" --strip-components=1

# --- Neovide ---
NEOVIDE_TAG="${NEOVIDE_TAG:-latest}"
echo "[2/3] Fetching neovide..."
if [ "$NEOVIDE_TAG" = "latest" ]; then
  NEOVIDE_URL=$(curl -fsSL "https://api.github.com/repos/neovide/neovide/releases/latest" \
    | grep -o '"browser_download_url": "[^"]*neovide-[0-9.]*-linux[^"]*"' | head -1 \
    | cut -d'"' -f4)
else
  NEOVIDE_URL=$(curl -fsSL "https://api.github.com/repos/neovide/neovide/releases/tags/$NEOVIDE_TAG" \
    | grep -o '"browser_download_url": "[^"]*neovide-[0-9.]*-linux[^"]*"' | head -1 \
    | cut -d'"' -f4)
fi
if [ -z "$NEOVIDE_URL" ]; then
  echo "  WARN: could not find neovide linux binary, skipping"
else
  curl -fSL "$NEOVIDE_URL" -o "$LINUX_DIR/neovide/neovide"
  chmod +x "$LINUX_DIR/neovide/neovide"
fi

# --- GNU global ---
echo "[3/3] Fetching GNU global..."
GLOBAL_TAG="${GLOBAL_TAG:-6.6.12}"
curl -fSL "https://ftp.gnu.org/pub/gnu/global/global-$GLOBAL_TAG.tar.gz" \
  | tar xz -C /tmp/_global_build
cd "/tmp/_global_build/global-$GLOBAL_TAG"
./configure --prefix="$LINUX_DIR/global" --with-exuberant-ctags=ctags
make -j"$(nproc)"
make install
cd "$SCRIPT_DIR"
rm -rf /tmp/_global_build

echo "==== FETCH DONE ===="
echo "  nvim:     $LINUX_DIR/nvim/bin/nvim"
echo "  neovide:  $LINUX_DIR/neovide/neovide"
echo "  global:   $LINUX_DIR/global/bin/global"
