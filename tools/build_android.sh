#!/usr/bin/env bash
# Android 多架构交叉编译（NDK r26d / clang），产出可在 Termux 或安卓设备运行的 ELF。
# 用法:
#   bash tools/build_android.sh              # 编译全部架构到 build/<arch>/
#   bash tools/build_android.sh x86_64       # 只编指定架构
# 可选架构: aarch64 / armv7a / i686 / x86_64
set -euo pipefail
cd "$(dirname "$0")/.."

NDK="${NDK:-/home/user/ndk/android-ndk-r26d}"
API="${ANDROID_API:-24}"
BIN="$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin"
FLAGS="-std=c++17 -O2 -Wall -Wextra -Wpedantic -static-libstdc++"

declare -A TRIPLE=(
  [aarch64]="aarch64-linux-android"
  [armv7a]="armv7a-linux-androideabi"
  [i686]="i686-linux-android"
  [x86_64]="x86_64-linux-android"
)

if [ "${1:-all}" = "all" ]; then
  targets=("${!TRIPLE[@]}")
else
  [ -n "${TRIPLE[$1]+x}" ] || { echo "未知架构: $1（可选: ${!TRIPLE[*]}）" >&2; exit 1; }
  targets=("$1")
fi

for arch in "${targets[@]}"; do
  CXX="$BIN/${TRIPLE[$arch]}${API}-clang++"
  [ -x "$CXX" ] || { echo "未找到 NDK 编译器: $CXX" >&2; exit 1; }
  OUT="build/$arch"
  mkdir -p "$OUT"
  echo "▸ [$arch] 多文件版 -> $OUT/badapple"
  "$CXX" $FLAGS src/main.cpp -o "$OUT/badapple"
  echo "▸ [$arch] 单文件版 -> $OUT/badapple-single"
  "$CXX" $FLAGS src/single-file/main_all.cpp -o "$OUT/badapple-single"
  file "$OUT/badapple" "$OUT/badapple-single" 2>/dev/null || true
done
echo "✔ 完成: ${targets[*]}"
