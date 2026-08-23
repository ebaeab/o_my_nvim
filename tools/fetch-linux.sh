#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PACK_DIR="$(dirname "$SCRIPT_DIR")"
LINUX_DIR="$PACK_DIR/apps/linux"

# --- Architecture detection ---
MACHINE="$(uname -m)"
case "$MACHINE" in
  x86_64|amd64)
    NVIM_ARCH="x86_64"
    NEOVIDE_ARCH="x86_64" ;;
  aarch64|arm64)
    NVIM_ARCH="arm64"
    NEOVIDE_ARCH="" ;;   # neovide has no official linux arm64 build
  *)
    echo "  WARN: unsupported architecture '$MACHINE', skipping nvim/neovide"
    NVIM_ARCH=""
    NEOVIDE_ARCH="" ;;
esac

# --- Neovim ---
NVIM_VERSION="${NVIM_VERSION:-stable}"
if command -v nvim >/dev/null 2>&1; then
  echo "[1/3] neovim already installed at $(command -v nvim), skipping"
elif [ -z "$NVIM_ARCH" ]; then
  echo "[1/3] skipping neovim (unsupported architecture: $MACHINE)"
else
  echo "[1/3] Fetching neovim ($NVIM_VERSION, linux-$NVIM_ARCH)..."
  mkdir -p "$LINUX_DIR/nvim"
  curl -fSL "https://ghfast.top/https://github.com/neovim/neovim/releases/download/$NVIM_VERSION/nvim-linux-$NVIM_ARCH.tar.gz" \
    | tar xz -C "$LINUX_DIR/nvim" --strip-components=1
fi

# --- Neovide ---
NEOVIDE_TAG="${NEOVIDE_TAG:-latest}"
if command -v neovide >/dev/null 2>&1; then
  echo "[2/3] neovide already installed at $(command -v neovide), skipping"
elif [ -f "$LINUX_DIR/neovide/neovide" ]; then
  echo "[2/3] neovide already downloaded at $LINUX_DIR/neovide, skipping"
elif [ -z "$NEOVIDE_ARCH" ]; then
  echo "[2/3] skipping neovide: no official linux-$MACHINE build"
  echo "        (build from source with: cargo install neovide)"
else
  echo "[2/3] Fetching neovide..."
  if [ "$NEOVIDE_TAG" = "latest" ]; then
    NEOVIDE_API="https://api.github.com/repos/neovide/neovide/releases/latest"
  else
    NEOVIDE_API="https://api.github.com/repos/neovide/neovide/releases/tags/$NEOVIDE_TAG"
  fi
  NEOVIDE_URL=$(curl -fsSL "$NEOVIDE_API" \
    | grep -o "\"browser_download_url\": \"[^\"]*neovide-linux-$NEOVIDE_ARCH\.tar\"" | head -1 \
    | cut -d'"' -f4)
  if [ -z "$NEOVIDE_URL" ]; then
    echo "  WARN: could not find neovide linux binary, skipping"
  else
    mkdir -p "$LINUX_DIR/neovide"
    curl -fSL --retry 3 --retry-all-errors "https://ghfast.top/$NEOVIDE_URL" -o /tmp/neovide.tar
    tar x -C "$LINUX_DIR/neovide" -f /tmp/neovide.tar
    rm -f /tmp/neovide.tar
    chmod +x "$LINUX_DIR/neovide/neovide"
  fi
fi

# --- GNU global ---
echo "[3/3] Fetching GNU global..."
GLOBAL_TAG="${GLOBAL_TAG:-6.6.12}"
GLOBAL_URL="https://mirrors.tuna.tsinghua.edu.cn/gnu/global/global-$GLOBAL_TAG.tar.gz"
if ! curl -fSL "$GLOBAL_URL" -o /tmp/global.tar.gz; then
  echo "  WARN: TUNA mirror failed, falling back to ftp.gnu.org"
  GLOBAL_URL="https://ftp.gnu.org/pub/gnu/global/global-$GLOBAL_TAG.tar.gz"
  curl -fSL "$GLOBAL_URL" -o /tmp/global.tar.gz
fi
mkdir -p /tmp/_global_build
tar xz -C /tmp/_global_build -f /tmp/global.tar.gz
rm -f /tmp/global.tar.gz
cd "/tmp/_global_build/global-$GLOBAL_TAG"
GLOBAL_CONFIGURE_FLAGS="--prefix=$LINUX_DIR/global --with-exuberant-ctags=ctags"
if ! echo '#include <curses.h>' | "${CC:-cc}" -E - >/dev/null 2>&1; then
  echo "  WARN: curses headers not found, building without gtags-cscope"
  echo "        To get full gtags-cscope support, install it first and rerun:"
  echo "          sudo apt install libncurses-dev"
  GLOBAL_CONFIGURE_FLAGS="$GLOBAL_CONFIGURE_FLAGS --disable-gtagscscope"
fi
./configure $GLOBAL_CONFIGURE_FLAGS
make -j"$(nproc)" CFLAGS="-O2 -Wno-error=incompatible-pointer-types -Wno-error=int-conversion"
make install
cd "$SCRIPT_DIR"
rm -rf /tmp/_global_build

echo "==== FETCH DONE ===="
echo "  nvim:     $LINUX_DIR/nvim/bin/nvim"
echo "  neovide:  $LINUX_DIR/neovide/neovide"
echo "  global:   $LINUX_DIR/global/bin/global"
