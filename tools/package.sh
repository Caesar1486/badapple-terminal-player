#!/usr/bin/env bash
# 打发行包：三个平台各一个，包内 30/60 两档都能放。
# 用法: bash tools/package.sh   → 产物在 build/dist/
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/dist build/dist_tmp

need() { [ -f "$1" ] || { echo "缺少 $1，先跑 tools/build_asm.sh 和 tools/make_pcm.sh" >&2; exit 1; }; }
need build/badapple_asm
need build/badapple_arm64
need build/badapple.exe
need data/frames.bin
need assets/audio.pcm
python3 tools/make_frames60.py >/dev/null

work=build/dist_tmp
rm -rf "$work"; rm -f build/dist/*
trap 'rm -rf "$work"' EXIT

linux_note() {
cat <<EOF
Bad Apple!! 终端播放器 · Linux x86_64

直接运行就是 30 fps，不用按任何键：
  ./badapple_asm
要 60 fps：
  ./badapple_asm --fps 60
两档都是完整 3 分 39 秒，都有声音。

包内 data/frames.bin 是 30 帧用，data/frames60.bin 是 60 帧用，assets/audio.pcm 是整首歌。
没有声卡会自动静音，画面照常。

常用参数：
  --fps 60            直接播 60 帧
  --start 3000        从第 3000 帧开始
  --limit 300         只放 300 帧
  --plain             只出字符，不出颜色
  --no-audio          静音
  --device null       换 ALSA 设备

环境：64 位 Linux、glibc 2.17+、libasound2；终端至少 80 列，UTF-8。
EOF
}

android_note() {
cat <<EOF
Bad Apple!! 终端播放器 · 安卓 arm64（Termux）

  chmod +x badapple_arm64
  ./badapple_arm64
↑/↓ 选中，回车开始；也可以直接按 1 播 30 帧、2 播 60 帧、3 退出。
画面按 80×30 从视频逐帧采样，30/60 两档都已校正。
画面用边缘星点勾轮廓、内部细纹抖动填充，窄终端自动 2×2 采样。
启动按终端尺寸排版：宽取满列，高按 4:3 视觉比例算，屏幕够高就铺满，
画面下方一条进度线。终端行列变化（软键盘弹起、收起、旋转）会重算重绘，不会串行。
不想看菜单：
  ./badapple_arm64 --fps 60
两档都是完整 3 分 39 秒，都有声音。

包内 data/frames.bin 是 30 帧用，data/frames60.bin 是 60 帧用，assets/audio.pcm 是整首歌。
需要 Android 8 以上（走 AAudio 出声），不需要 root，不需要装任何依赖。

要是报 cannot execute 或者 linker 错误（老系统没有 AAudio），改用同目录的
badapple_arm64_static，静态链接，只有画面没有声音。

常用参数同上（--fps / --start / --limit / --plain / --no-audio）。
启动后会按终端实际尺寸铺满，行列变化会自动重排，不折行。
EOF
}

windows_note() {
cat <<EOF
Bad Apple!! 终端播放器 · Windows 10/11 x64

双击或在 cmd / PowerShell 里运行，直接就是 30 fps：
  badapple.exe
要 60 fps，先设环境变量再运行：
  set BADAPPLE_FPS=60
  badapple.exe
两档都是完整 3 分 39 秒，都有声音。

包内 data\frames.bin 是 30 帧用，data\frames60.bin 是 60 帧用，assets\audio.pcm 是整首歌。


其它环境变量：
  BADAPPLE_START   起始帧
  BADAPPLE_LIMIT   播放帧数
  BADAPPLE_PLAIN=1 只出字符
  BADAPPLE_FILE    换帧文件路径
  BADAPPLE_PCM     换音轨路径

环境：Windows 10 1809+ / 11 x64，控制台窗口至少 80 列。
EOF
}

d="$work/linux"; mkdir -p "$d/data" "$d/assets"
cp build/badapple_asm "$d/"; cp data/frames.bin data/frames60.bin "$d/data/"; cp assets/audio.pcm "$d/assets/"
linux_note > "$d/说明.txt"
tar czf "build/dist/badapple-linux-x86_64.tar.gz" -C "$d" .

d="$work/android"; mkdir -p "$d/data" "$d/assets"
cp build/badapple_arm64 build/badapple_arm64_static "$d/"; cp data/frames.bin data/frames60.bin "$d/data/"; cp assets/audio.pcm "$d/assets/"
android_note > "$d/说明.txt"
tar czf "build/dist/badapple-android-arm64.tar.gz" -C "$d" .

d="$work/windows"; mkdir -p "$d/data" "$d/assets"
cp build/badapple.exe "$d/"; cp data/frames.bin data/frames60.bin "$d/data/"; cp assets/audio.pcm "$d/assets/"
windows_note > "$d/说明.txt"
( cd "$d" && zip -q -r "$OLDPWD/build/dist/badapple-windows-x64.zip" . )

ls -lh build/dist
