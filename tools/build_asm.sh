#!/usr/bin/env bash
# 用汇编器和链接器出三个平台的二进制。
# 用法: bash tools/build_asm.sh [linux|android|windows]
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build

case "${1:-linux}" in
  linux)
    as --64 -o build/badapple_linux.o asm/x86_64/badapple.S
    ld -s -o build/badapple_asm build/badapple_linux.o \
       -dynamic-linker /lib64/ld-linux-x86-64.so.2 \
       -L/usr/lib/x86_64-linux-gnu -lasound
    echo "build/badapple_asm"
    ;;
  android)
    if [ -z "${ANDROID_NDK:-}" ]; then
      ANDROID_NDK=$(ls -d "${ANDROID_HOME:-/usr/local/lib/android/sdk}"/ndk/* 2>/dev/null | tail -1)
    fi
    : "${ANDROID_NDK:?设置 ANDROID_NDK 指向 NDK 目录}"
    CC="$ANDROID_NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android26-clang"
    sed 's/^\.set WITH_AUDIO, 0$/.set WITH_AUDIO, 1/' asm/aarch64/badapple.S > build/badapple_audio.s
    "$CC" -nostdlib -fPIE -pie -s -O2 \
       -o build/badapple_arm64 build/badapple_audio.s -laaudio
    echo "build/badapple_arm64"
    ;;
  android-static)
    if [ -z "${ANDROID_NDK:-}" ]; then
      ANDROID_NDK=$(ls -d "${ANDROID_HOME:-/usr/local/lib/android/sdk}"/ndk/* 2>/dev/null | tail -1)
    fi
    : "${ANDROID_NDK:?设置 ANDROID_NDK 指向 NDK 目录}"
    CC="$ANDROID_NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android26-clang"
    "$CC" -nostdlib -static-pie -s -O2 -o build/badapple_arm64_static asm/aarch64/badapple.S
    echo "build/badapple_arm64_static"
    ;;
  windows)
    AS=${MINGW_AS:-$(command -v x86_64-w64-mingw32-as || command -v as)}
    LD=${MINGW_LD:-$(command -v x86_64-w64-mingw32-ld || command -v ld)}
    "$AS" --64 -o build/badapple_win.o asm/win64/badapple.S
    MINGW_LIB="${MINGW_LIB:-/usr/x86_64-w64-mingw32/lib}"
    "$LD" -s --no-insert-timestamp -o build/badapple.exe build/badapple_win.o \
       -e _start --subsystem console -L"$MINGW_LIB" -lkernel32 -lwinmm
    echo "build/badapple.exe"
    ;;
  *)
    echo "用法: bash tools/build_asm.sh [linux|android|windows]" >&2
    exit 1
    ;;
esac
