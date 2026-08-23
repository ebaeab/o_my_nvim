#!/usr/bin/env bash
# Fetch Linux nvim/neovide/GNU global binaries into apps/linux/<arch>/.
#
# Both x86_64 and arm64 builds are committed to the repo; deploy.sh picks
# the tree matching the target machine's architecture. Run this script only
# to bump versions or to (re)build an arch that is not present.
#
# Idempotent: a step whose artifact already exists is skipped on re-run;
# pass -f to force a full re-execution of every step.
#
# Usage:
#   ./tools/fetch-linux.sh [-f]
#   LINUX_ARCH=arm64 ./tools/fetch-linux.sh   # fetch/build the other arch
# Env overrides: LINUX_ARCH (x86_64|arm64, default = host arch),
# NVIM_VERSION (default stable), NEOVIDE_TAG (default latest),
# GLOBAL_TAG (default 6.6.12).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PACK_DIR="$(dirname "$SCRIPT_DIR")"
LINUX_DIR="$PACK_DIR/apps/linux"

. "$SCRIPT_DIR/_common.sh"

WORK="$(mktemp -d /tmp/fetch-linux.XXXXXX)"
trap 'rm -rf "$WORK"' EXIT

# --- Architecture detection (override with LINUX_ARCH) ---
case "$(uname -m)" in
  x86_64|amd64) HOST_ARCH="x86_64" ;;
  aarch64|arm64) HOST_ARCH="arm64" ;;
  *) HOST_ARCH="" ;;
esac
LINUX_ARCH="${LINUX_ARCH:-$HOST_ARCH}"
case "$LINUX_ARCH" in
  x86_64)
    NVIM_ARCH="x86_64"
    NEOVIDE_ARCH="x86_64"
    GLOBAL_HOST=""                     # native build
    CC_BIN="${CC:-cc}" ;;
  arm64)
    NVIM_ARCH="arm64"
    NEOVIDE_ARCH=""                    # neovide has no official linux arm64 build
    if [ "$HOST_ARCH" = "arm64" ]; then
      GLOBAL_HOST=""                   # native build on an arm64 machine
      CC_BIN="${CC:-cc}"
    else
      GLOBAL_HOST="--host=aarch64-linux-gnu"   # cross-compile (needs gcc-aarch64-linux-gnu)
      CC_BIN="${CC:-aarch64-linux-gnu-gcc}"
    fi ;;
  *)
    echo "  ERROR: unknown LINUX_ARCH '$LINUX_ARCH' (use x86_64 or arm64)" >&2
    exit 1 ;;
esac
ARCH_DIR="$LINUX_DIR/$LINUX_ARCH"

# --- Neovim ---
# Artifact: the full install tree (deploy.sh symlinks it into PATH; nvim
# resolves its runtime relative to the real binary path). Note: a nvim
# installed system-wide on the *packaging* machine must NOT suppress
# bundling — the tree in apps/linux/ is the artifact that matters.
echo "[1/3] nvim ($LINUX_ARCH) -> $ARCH_DIR/nvim"
if ! skip "nvim $NVIM_ARCH tree" "$ARCH_DIR/nvim/bin/nvim"; then
  rm -rf "$ARCH_DIR/nvim"   # clears partial trees and is the -f redo path
  NVIM_VERSION="${NVIM_VERSION:-stable}"
  echo "  fetching neovim ($NVIM_VERSION, linux-$NVIM_ARCH)..."
  mkdir -p "$ARCH_DIR/nvim"
  dl "https://github.com/neovim/neovim/releases/download/$NVIM_VERSION/nvim-linux-$NVIM_ARCH.tar.gz" "$WORK/nvim.tar.gz"
  tar xz -C "$ARCH_DIR/nvim" -f "$WORK/nvim.tar.gz" --strip-components=1
fi

# --- Neovide ---
echo "[2/3] neovide ($LINUX_ARCH) -> $ARCH_DIR/neovide/neovide"
if [ -z "$NEOVIDE_ARCH" ]; then
  echo "  skipping neovide: no official linux-$LINUX_ARCH build"
  echo "        (build from source with: cargo install neovide)"
elif ! skip "neovide $NEOVIDE_ARCH binary" "$ARCH_DIR/neovide/neovide"; then
  rm -rf "$ARCH_DIR/neovide"
  NEOVIDE_TAG="${NEOVIDE_TAG:-latest}"
  echo "  fetching neovide..."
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
    mkdir -p "$ARCH_DIR/neovide"
    dl "$NEOVIDE_URL" "$WORK/neovide.tar"
    tar x -C "$ARCH_DIR/neovide" -f "$WORK/neovide.tar"
    chmod +x "$ARCH_DIR/neovide/neovide"
  fi
fi

# --- GNU global (built from source; cross-compiled when LINUX_ARCH != host) ---
echo "[3/3] GNU global ($LINUX_ARCH) -> $ARCH_DIR/global"
if ! skip "GNU global build" "$ARCH_DIR/global/bin/global"; then
  rm -rf "$ARCH_DIR/global" "$WORK/global-src"
  GLOBAL_TAG="${GLOBAL_TAG:-6.6.12}"
  GLOBAL_URL="https://mirrors.tuna.tsinghua.edu.cn/gnu/global/global-$GLOBAL_TAG.tar.gz"
  # TUNA/ftp are not GitHub — fetch directly, no ghfast.top mirror
  if ! curl -fSL "$GLOBAL_URL" -o "$WORK/global.tar.gz"; then
    echo "  WARN: TUNA mirror failed, falling back to ftp.gnu.org"
    GLOBAL_URL="https://ftp.gnu.org/pub/gnu/global/global-$GLOBAL_TAG.tar.gz"
    curl -fSL "$GLOBAL_URL" -o "$WORK/global.tar.gz"
  fi
  mkdir -p "$WORK/global-src"
  tar xz -C "$WORK/global-src" -f "$WORK/global.tar.gz"
  cd "$WORK/global-src/global-$GLOBAL_TAG"
  GLOBAL_CONFIGURE_FLAGS="--prefix=$ARCH_DIR/global --with-exuberant-ctags=ctags $GLOBAL_HOST"
  # Probe both the header AND the link: a header-only check passes while the
  # arm64 lib is missing (host headers leak into the cross include path),
  # which then fails at make time with "cannot find -lncurses".
  if ! echo '#include <curses.h>' | "$CC_BIN" -E - >/dev/null 2>&1 \
     || ! echo 'int main(void){return 0;}' | "$CC_BIN" -x c - -lncurses -o /dev/null >/dev/null 2>&1; then
    echo "  WARN: curses header/lib not usable for $LINUX_ARCH, building without gtags-cscope"
    echo "        To get full gtags-cscope support, install ncurses dev for $LINUX_ARCH and rerun:"
    echo "          native:  sudo apt install libncurses-dev"
    echo "          cross:   fetch arm64 libncurses-dev/libncurses6/libtinfo6 .debs from ports.ubuntu.com"
    echo "                   and extract them into the cross sysroot (e.g. /usr/aarch64-linux-gnu/{include,lib})"
    GLOBAL_CONFIGURE_FLAGS="$GLOBAL_CONFIGURE_FLAGS --disable-gtagscscope"
  fi
  ./configure $GLOBAL_CONFIGURE_FLAGS
  make -j"$(nproc)" CC="$CC_BIN" CFLAGS="-O2 -Wno-error=incompatible-pointer-types -Wno-error=int-conversion"
  make install
  cd "$SCRIPT_DIR"
fi

echo "==== FETCH DONE ($LINUX_ARCH) ===="
echo "  nvim:     $ARCH_DIR/nvim/bin/nvim"
echo "  neovide:  $ARCH_DIR/neovide/neovide"
echo "  global:   $ARCH_DIR/global/bin/global"
