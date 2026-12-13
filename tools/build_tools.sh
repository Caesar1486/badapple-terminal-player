#!/usr/bin/env bash
# 用 as + ld 编译 asm/tools 下的辅助工具，不经过任何 Python/C。
# 用法: bash tools/build_tools.sh
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
for s in asm/tools/*.S; do
  n=$(basename "$s" .S)
  as --64 -o "build/$n.o" "$s"
  ld -o "build/$n" "build/$n.o"
  echo "build/$n"
done
