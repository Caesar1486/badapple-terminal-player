#!/usr/bin/env bash
# 一键开箱脚本：自动安装 C++ 编译器 -> 编译播放器 -> 提示运行
# 适用：Termux (Android) / Debian/Ubuntu / 其他带 g++ 或 clang++ 的环境
set -euo pipefail
cd "$(dirname "$0")"

# ---------- 样式 ----------
if [ -t 1 ]; then
  G=$'\033[32m'; Y=$'\033[33m'; B=$'\033[36m'; R=$'\033[31m'; N=$'\033[0m'
else
  G=; Y=; B=; R=; N=
fi
info() { echo "${B}▸${N} $*"; }
ok()   { echo "${G}✔${N} $*"; }
warn() { echo "${Y}!${N} $*"; }
die()  { echo "${R}✘${N} $*" >&2; exit 1; }

# ---------- 1. 检测/安装编译器 ----------
CXX=""
if command -v g++ >/dev/null 2>&1; then
  CXX=g++
elif command -v clang++ >/dev/null 2>&1; then
  CXX=clang++
elif command -v pkg >/dev/null 2>&1; then
  info "检测到 Termux，更新软件源并安装 clang…"
  pkg update -y
  pkg install -y clang
  CXX=clang++
elif command -v apt-get >/dev/null 2>&1; then
  info "检测到 Debian/Ubuntu，安装 g++…"
  sudo apt-get update -y
  sudo apt-get install -y g++
  CXX=g++
else
  die "未找到 C++ 编译器，请先安装 g++ 或 clang++"
fi
ok "编译器: ${CXX}"

# ---------- 2. 编译 ----------
info "编译播放器…"
"$CXX" -std=c++17 -O2 -Wall -Wextra -Wpedantic src/main.cpp -o badapple
ok "编译完成: ./badapple"

# ---------- 2.5 音频后端（best-effort，缺失则画面静默降级）----------
if ! command -v aplay >/dev/null 2>&1 && ! command -v ffplay >/dev/null 2>&1; then
  info "安装音频后端（aplay / ffmpeg）…"
  if command -v pkg >/dev/null 2>&1; then
    pkg install -y alsa-utils ffmpeg || warn "音频后端安装未完成，将静音播放"
  elif command -v apt-get >/dev/null 2>&1; then
    sudo apt-get install -y alsa-utils ffmpeg || warn "音频后端安装未完成，将静音播放"
  fi
fi

# ---------- 3. 完成 ----------
cat <<EOF

${G}🎉 开箱完成！${N}

播放命令：
  ${B}./badapple${N}              全片播放 (30fps)
  ${B}./badapple --fps 60${N}     60fps 更流畅
  ${B}./badapple --loop${N}       循环播放
  ${B}./badapple --info${N}       查看帧数尺寸
  ${B}./badapple --dump 150${N}   查看第 150 帧

提示：手机终端建议横屏；若画面滚动堆叠，说明终端不支持 ANSI 转义。
EOF
