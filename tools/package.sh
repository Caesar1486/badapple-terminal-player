#!/usr/bin/env bash
# 打发行包：每个平台一包，里面带可执行文件、帧数据和说明。
# 用法: bash tools/package.sh   → 产物在 build/dist/
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/dist

need() { [ -f "$1" ] || { echo "缺少 $1，先跑 tools/build_asm.sh" >&2; exit 1; }; }
need build/badapple_asm
need build/badapple_arm64
need build/badapple.exe
need data/frames.bin

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# Linux
mkdir -p "$work/linux/data"
cp build/badapple_asm "$work/linux/"
cp data/frames.bin "$work/linux/data/"
cat > "$work/linux/说明.txt" <<'EOF'
Bad Apple!! 终端播放器（Linux x86_64，纯汇编）

直接运行：
  ./badapple_asm

默认读 data/frames.bin，30fps。要声音就把 assets/audio_30.pcm 放进来
（没有就静音播，画面照常）。

常用参数：
  --fps 60            60 帧每秒
  --start 3000        从第 3000 帧开始
  --limit 300         只放 300 帧
  --plain             只出字符，不出颜色
  --no-audio          静音
  --device null       换 ALSA 设备

环境：64 位 Linux、glibc、libasound2；终端宽度至少 80 列，UTF-8。
EOF
tar czf build/dist/badapple-linux-x86_64.tar.gz -C "$work/linux" .

# Android
mkdir -p "$work/android/data"
cp build/badapple_arm64 "$work/android/"
cp data/frames.bin "$work/android/data/"
cat > "$work/android/说明.txt" <<'EOF'
Bad Apple!! 终端播放器（安卓 arm64 / Termux，纯汇编）

  chmod +x badapple_arm64
  ./badapple_arm64

默认读 data/frames.bin，30fps。这一版没有声音。
终端宽度至少 80 列；Termux 里双指缩小字体就能到 80 列。

常用参数同上（--fps / --start / --limit / --plain）。
环境：arm64 安卓 7 以上，Termux，不需要 root。
EOF
tar czf build/dist/badapple-android-arm64.tar.gz -C "$work/android" .

# Windows
mkdir -p "$work/windows/data"
cp build/badapple.exe "$work/windows/"
cp data/frames.bin "$work/windows/data/"
cat > "$work/windows/说明.txt" <<'EOF'
Bad Apple!! 终端播放器（Windows x64，纯汇编）

双击或在 cmd / PowerShell 里运行：
  badapple.exe

参数用环境变量：
  set BADAPPLE_FPS=30
  set BADAPPLE_START=0
  set BADAPPLE_LIMIT=6572
  set BADAPPLE_PLAIN=1
  badapple.exe

默认读 data\frames.bin。这一版没有声音。
环境：Windows 10/11 x64，控制台窗口宽度至少 80 列。
EOF
(cd "$work/windows" && zip -q -r "$OLDPWD/build/dist/badapple-windows-x64.zip" .)

# 音频包
if [ -f assets/audio_30.pcm ]; then
  mkdir -p "$work/audio/assets"
  cp assets/audio_30.pcm "$work/audio/assets/"
  tar czf build/dist/badapple-audio-pcm.tar.gz -C "$work/audio" .
fi

ls -lh build/dist
