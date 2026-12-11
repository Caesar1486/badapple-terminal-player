#!/usr/bin/env bash
# Android arm64 交叉编译（NDK r26d / clang），产出可在 Termux 或安卓设备运行的 ELF。
# 仅做编译验证；本机无需安卓设备。用法:
#   NDK=/path/to/android-ndk-r26d bash tools/build_android.sh [out_dir]
set -euo pipefail
cd "$(dirname "$0")/.."

NDK="${NDK:-/home/user/ndk/android-ndk-r26d}"
API="${ANDROID_API:-24}"
OUT="${1:-build/android-arm64}"
CXX="$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android${API}-clang++"

if [ ! -x "$CXX" ]; then
  echo "未找到 NDK 编译器: $CXX" >&2
  echo "请设置 NDK 指向解压后的 android-ndk-r26d 目录。" >&2
  exit 1
fi

mkdir -p "$OUT"
FLAGS="-std=c++17 -O2 -Wall -Wextra -Wpedantic -static-libstdc++"

echo "▸ 编译多文件版 -> $OUT/badapple"
"$CXX" $FLAGS src/main.cpp -o "$OUT/badapple"

echo "▸ 编译单文件版 -> $OUT/badapple-single"
"$CXX" $FLAGS src/single-file/main_all.cpp -o "$OUT/badapple-single"

echo "✔ 完成: $OUT"
file "$OUT/badapple" "$OUT/badapple-single" 2>/dev/null || true
