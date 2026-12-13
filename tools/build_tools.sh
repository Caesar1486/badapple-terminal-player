#!/usr/bin/env bash
# 编译 asm/tools 下的辅助工具，三个平台各自一份，不经过 Python/C。
# 用法: bash tools/build_tools.sh [linux|android|windows|all]
set -uo pipefail
cd "$(dirname "$0")/.."

plat=${1:-all}
NDK=${ANDROID_NDK_HOME:-$(ls -d /home/user/ndk/android-ndk-* 2>/dev/null | tail -1)}
AARCH64_CC=${AARCH64_CC:-}
if [ -z "$AARCH64_CC" ] && [ -n "$NDK" ]; then
  AARCH64_CC=$(ls "$NDK"/toolchains/llvm/prebuilt/*/bin/aarch64-linux-android21-clang 2>/dev/null | head -1)
fi

build_linux() {
  mkdir -p build
  for s in asm/tools/*.S; do
    n=$(basename "$s" .S)
    as --64 -o "build/$n.o" "$s" || return 1
    ld -o "build/$n" "build/$n.o" || return 1
    echo "build/$n"
  done
}

build_android() {
  if [ -z "$AARCH64_CC" ]; then
    echo "没有 aarch64 交叉编译器（设 ANDROID_NDK_HOME 或 AARCH64_CC）" >&2
    return 1
  fi
  mkdir -p build/tools/aarch64
  for s in asm/tools/aarch64/*.S; do
    n=$(basename "$s" .S)
    "$AARCH64_CC" -static -nostdlib -s -O2 -o "build/tools/aarch64/$n" "$s" || return 1
    echo "build/tools/aarch64/$n"
  done
}

build_windows() {
  mkdir -p build/tools/win64
  AS=${MINGW_AS:-$(command -v x86_64-w64-mingw32-as || command -v as || true)}
  LD=${MINGW_LD:-$(command -v x86_64-w64-mingw32-ld || command -v ld || true)}
  LIB=${MINGW_LIB:-/usr/x86_64-w64-mingw32/lib}
  for s in asm/tools/win64/*.S; do
    n=$(basename "$s" .S)
    "$AS" --64 -I asm/tools/win64 -o "build/tools/win64/$n.o" "$s" || return 1
    if [ -n "$LD" ] && [ -d "$LIB" ]; then
      "$LD" -o "build/tools/win64/$n.exe" "build/tools/win64/$n.o" \
        -e _start --subsystem console -L"$LIB" -lkernel32 || return 1
      echo "build/tools/win64/$n.exe"
    else
      rm -f "build/tools/win64/$n.exe"
      echo "build/tools/win64/$n.o"
    fi
  done
}

case "$plat" in
  linux)   build_linux ;;
  android) build_android ;;
  windows) build_windows ;;
  all)     build_linux; build_android || true; build_windows || true ;;
  *) echo "未知平台: $plat" >&2; exit 2 ;;
esac
