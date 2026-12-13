#!/usr/bin/env bash
# 打发行包：三平台 × 30/60 帧，每包自带帧数据和对应音轨。
# 用法: bash tools/package.sh   → 产物在 build/dist/
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/dist build/dist_tmp

need() { [ -f "$1" ] || { echo "缺少 $1，先跑 tools/build_asm.sh 和 tools/make_pcm.sh" >&2; exit 1; }; }
need build/badapple_asm
need build/badapple_arm64
need build/badapple.exe
need data/frames.bin
need assets/audio_30.pcm
need assets/audio_60.pcm

work=build/dist_tmp
rm -rf "$work"
trap 'rm -rf "$work"' EXIT

linux_note() {
cat <<EOF
Bad Apple!! 终端播放器 · Linux x86_64 · $1fps · 纯汇编

直接运行，先出菜单：
  ./badapple_asm
要跳过菜单直接播 $1fps：
  ./badapple_asm --fps $1

默认读 data/frames.bin 和 assets 里的音轨；30fps 用 audio_30.pcm，60fps 用 audio_60.pcm，两档音轨都在包里。
没有声卡会自动静音，画面照常。

常用参数：
  --start 3000        从第 3000 帧开始
  --limit 300         只放 300 帧
  --plain             只出字符，不出颜色
  --no-audio          静音
  --device null       换 ALSA 设备

环境：64 位 Linux、glibc、libasound2；终端至少 80 列，UTF-8。
EOF
}

android_note() {
cat <<EOF
Bad Apple!! 终端播放器 · 安卓 arm64（Termux）· $1fps · 纯汇编

  chmod +x badapple_arm64
  ./badapple_arm64
先出菜单，1 播 30 帧，2 播 60 帧，3 退出。
要跳过菜单直接播 $1fps：./badapple_arm64 --fps $1

默认读 data/frames.bin 和 assets 里的音轨，两档音轨都在包里。需要 Android 8 以上（走 AAudio 出声），
不需要 root，不需要装任何依赖。

要是报 cannot execute 或者 linker 错误（老系统没有 AAudio），改用同目录的
badapple_arm64_static，那一份是静态链接、没有声音的兜底版。

常用参数同上（--start / --limit / --plain / --no-audio）。
终端宽度至少 80 列，Termux 里双指缩小字体就行。
EOF
}

windows_note() {
cat <<EOF
Bad Apple!! 终端播放器 · Windows 10/11 x64 · $1fps · 纯汇编

双击或在 cmd / PowerShell 里运行，先出菜单：
  badapple.exe

这个包默认 $1fps；换帧率就设环境变量：
  set BADAPPLE_FPS=$1
  badapple.exe

其它环境变量：
  BADAPPLE_START   起始帧
  BADAPPLE_LIMIT   播放帧数
  BADAPPLE_PLAIN=1 只出字符
  BADAPPLE_FILE    换帧文件路径
  BADAPPLE_PCM     换音轨路径

环境：Windows 10/11 x64，控制台窗口至少 80 列。
EOF
}

for fps in 30 60; do
  d="$work/linux-$fps"; mkdir -p "$d/data" "$d/assets"
  cp build/badapple_asm "$d/"; cp data/frames.bin "$d/data/"; cp assets/audio_30.pcm assets/audio_60.pcm "$d/assets/"
  linux_note "$fps" > "$d/说明.txt"
  tar czf "build/dist/badapple-linux-x86_64-${fps}fps.tar.gz" -C "$d" .

  d="$work/android-$fps"; mkdir -p "$d/data" "$d/assets"
  cp build/badapple_arm64 "$d/"; cp build/badapple_arm64_static "$d/"; cp data/frames.bin "$d/data/"; cp assets/audio_30.pcm assets/audio_60.pcm "$d/assets/"
  android_note "$fps" > "$d/说明.txt"
  tar czf "build/dist/badapple-android-arm64-${fps}fps.tar.gz" -C "$d" .

  d="$work/windows-$fps"; mkdir -p "$d/data" "$d/assets"
  cp build/badapple.exe "$d/"; cp data/frames.bin "$d/data/"; cp assets/audio_30.pcm assets/audio_60.pcm "$d/assets/"
  windows_note "$fps" > "$d/说明.txt"
  (cd "$d" && zip -q -r "$OLDPWD/build/dist/badapple-windows-x64-${fps}fps.zip" .)
done

ls -lh build/dist
