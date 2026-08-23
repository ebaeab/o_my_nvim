#!/usr/bin/env bash
# Download clangd binaries + builtin headers into data/clangd/<platform>/.
#
# Why the sources differ per platform:
#   - linux-x86_64 / windows: the clangd/clangd standalone release
#     (clangd-linux-*.zip / clangd-windows-*.zip) - it has NO arm64 build.
#   - linux-arm64: the last lightweight official LLVM aarch64 tarball
#     (clang+llvm-19.x-aarch64-linux-gnu.tar.xz). LLVM 20+ only ships the
#     ~1.7GB full "LLVM-*-Linux-ARM64.tar.xz", so 19.x is kept for arm64.
#
# Idempotent: a platform whose binaries already exist is skipped on re-run;
# pass -f to force a full re-download.
#
# Usage:
#   ./tools/fetch-clangd.sh [-f] [linux-x86_64|linux-arm64|windows|all]
#     (default: all)
#
# Requires: curl, tar (xz), python3 (zip extraction). The arm64 tarball is
# ~1.1GB; only bin/clangd and lib/clang are kept after extraction.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PACK_DIR="$(dirname "$SCRIPT_DIR")"
OUT_DIR="$PACK_DIR/data/clangd"
CLANGD_VERSION="${CLANGD_VERSION:-22.1.6}"         # clangd/clangd standalone release
LLVM_ARM64_VERSION="${LLVM_ARM64_VERSION:-19.1.7}"  # llvm-project release for arm64
WORK="$(mktemp -d /tmp/clangd-fetch.XXXXXX)"
trap 'rm -rf "$WORK"' EXIT

. "$SCRIPT_DIR/_common.sh"

mkdir -p "$OUT_DIR/linux-x86_64" "$OUT_DIR/linux-arm64" "$OUT_DIR/windows"

extract_zip_member() { # zip member-suffix out  (keeps the last path segment)
  python3 - "$1" "$2" "$3" <<'PY'
import sys, zipfile
zf = zipfile.ZipFile(sys.argv[1])
member = next(n for n in zf.namelist() if n.endswith(sys.argv[2]))
with open(sys.argv[3], 'wb') as f:
    f.write(zf.read(member))
PY
}

fetch_linux_x86_64() {
  local bin="$OUT_DIR/linux-x86_64/clangd"
  if skip "clangd linux-x86_64" "$bin"; then
    return
  fi
  rm -f "$bin"
  echo "  fetching clangd-linux-$CLANGD_VERSION.zip ..."
  dl "https://github.com/clangd/clangd/releases/download/$CLANGD_VERSION/clangd-linux-$CLANGD_VERSION.zip" "$WORK/clangd.zip"
  extract_zip_member "$WORK/clangd.zip" "/bin/clangd" "$bin"
  chmod +x "$bin"
  echo "  linux-x86_64: $bin"
}

fetch_windows() {
  local bin="$OUT_DIR/windows/clangd.exe"
  if skip "clangd windows" "$bin"; then
    return
  fi
  rm -f "$bin"
  echo "  fetching clangd-windows-$CLANGD_VERSION.zip ..."
  dl "https://github.com/clangd/clangd/releases/download/$CLANGD_VERSION/clangd-windows-$CLANGD_VERSION.zip" "$WORK/clangd-win.zip"
  extract_zip_member "$WORK/clangd-win.zip" "/bin/clangd.exe" "$bin"
  echo "  windows: $bin"
}

fetch_linux_arm64() {
  local bin="$OUT_DIR/linux-arm64/clangd"
  local inc="$OUT_DIR/linux-arm64/lib/clang"
  if skip "clangd linux-arm64" "$bin" "$inc"; then
    return
  fi
  rm -rf "$OUT_DIR/linux-arm64"
  mkdir -p "$OUT_DIR/linux-arm64"
  local url="https://github.com/llvm/llvm-project/releases/download/llvmorg-$LLVM_ARM64_VERSION/clang+llvm-$LLVM_ARM64_VERSION-aarch64-linux-gnu.tar.xz"
  echo "  fetching clang+llvm-$LLVM_ARM64_VERSION-aarch64-linux-gnu.tar.xz (~1.1GB) ..."
  dl "$url" "$WORK/llvm.tar.xz"
  mkdir -p "$WORK/llvm"
  tar -xJf "$WORK/llvm.tar.xz" -C "$WORK/llvm" --strip-components=1
  cp "$WORK/llvm/bin/clangd" "$bin"
  chmod +x "$bin"
  # keep only include + share (clangd does not need the sanitizer runtimes
  # under lib/clang/<ver>/lib or lib/clang/<ver>/bin)
  local vdir="$(ls "$WORK/llvm/lib/clang" | head -1)"
  mkdir -p "$inc/$vdir"
  cp -a "$WORK/llvm/lib/clang/$vdir/include" "$WORK/llvm/lib/clang/$vdir/share" "$inc/$vdir/"
  echo "  linux-arm64: $bin + lib/clang/$vdir"
}

target="${1:-all}"
case "$target" in
  linux-x86_64) fetch_linux_x86_64 ;;
  linux-arm64)  fetch_linux_arm64 ;;
  windows)      fetch_windows ;;
  all)          fetch_linux_x86_64; fetch_linux_arm64; fetch_windows ;;
  *) echo "usage: $0 [-f] [linux-x86_64|linux-arm64|windows|all]"; exit 1 ;;
esac

echo "==== CLANGD DONE ===="
echo "  linux-x86_64: $OUT_DIR/linux-x86_64/clangd"
echo "  linux-arm64:  $OUT_DIR/linux-arm64/clangd"
echo "  windows:      $OUT_DIR/windows/clangd.exe"
