#!/usr/bin/env bash
# 全自动入口：检测环境 -> 安装依赖 -> 拉取素材（缺失时）-> 编译 -> 运行。
# 用法:
#   bash install.sh                 # 安装编译并以默认参数运行
#   bash install.sh --fps 60 --loop # 透传播放器参数
# 素材地址可通过环境变量覆盖：
#   DATA_URL=... AUDIO_URL=... bash install.sh
set -euo pipefail
cd "$(dirname "$0")"

# ---------- 素材地址 ----------
# 素材包：zip 内带 data/frames.bin 与 assets/audio.wav；优先于单文件地址。
# 默认拉取本仓库 Release 素材包，可用环境变量覆盖。
PACK_URL="${PACK_URL:-https://github.com/Caesar1486/badapple-terminal-player/releases/download/v1/assets-pack.zip}"
DATA_URL="${DATA_URL:-}"
AUDIO_URL="${AUDIO_URL:-}"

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

# ---------- 1. 检测包管理器并安装依赖 ----------
CXX=""
if command -v pkg >/dev/null 2>&1; then
  info "检测到 Termux，安装编译工具与基础音频后端…"
  pkg update -y
  pkg install -y clang curl unzip alsa-utils
  if ! pkg install -y ffmpeg 2>/dev/null; then
    warn "ffmpeg 安装失败，将优先使用 aplay 后端；都缺失则静音播放"
  fi
  CXX=clang++
elif command -v apt-get >/dev/null 2>&1; then
  info "检测到 Debian/Ubuntu，安装编译工具与基础音频后端…"
  sudo apt-get update -y
  sudo apt-get install -y g++ curl unzip alsa-utils
  if ! sudo apt-get install -y ffmpeg 2>/dev/null; then
    warn "ffmpeg 安装失败，将优先使用 aplay 后端；都缺失则静音播放"
  fi
  CXX=g++
else
  die "未识别的包管理器，请手动安装 C++17 编译器、curl、unzip 与音频后端（aplay/ffplay）"
fi
command -v "$CXX" >/dev/null 2>&1 || die "编译器 $CXX 不可用"
ok "编译器: ${CXX}"

# ---------- 2. 拉取缺失素材 ----------
mkdir -p data assets

# 素材包优先：下载并解压到项目根目录
if [ -n "$PACK_URL" ] && { [ ! -f data/frames.bin ] || [ ! -s data/frames.bin ]; }; then
  info "下载素材包…"
  # 临时目录：优先 $TMPDIR（Termux 的 /tmp 只读），不可写则退回当前目录
  pack_dir="${TMPDIR:-/tmp}"
  { [ -d "$pack_dir" ] && [ -w "$pack_dir" ]; } || pack_dir="$(pwd)"
  pack_tmp="$(mktemp "$pack_dir/ba_pack.XXXXXX.zip")"
  curl -fL --retry 3 --retry-delay 2 -o "$pack_tmp" "$PACK_URL"
  unzip -o -q "$pack_tmp" -d .
  rm -f "$pack_tmp"
fi

fetch() { # $1=目标路径  $2=地址  $3=名称
  if [ -f "$1" ] && [ -s "$1" ]; then
    ok "$3 已存在，跳过下载"
    return 0
  fi
  if [ -z "$2" ]; then
    warn "$3 未配置下载地址，请把本地素材放到 $1"
    return 1
  fi
  info "下载 $3 …"
  curl -fL --retry 3 --retry-delay 2 -o "$1" "$2"
  ok "$3 下载完成"
}

data_ok=0; audio_ok=0
fetch data/frames.bin  "$DATA_URL"  "帧数据"  && data_ok=1 || true
fetch assets/audio.wav "$AUDIO_URL" "音轨"    && audio_ok=1 || true

# ---------- 3. 编译 ----------
info "编译播放器…"
"$CXX" -std=c++17 -O2 -Wall -Wextra -Wpedantic src/main.cpp -o badapple
ok "编译完成: ./badapple"

if [ "$data_ok" -ne 1 ]; then
  warn "缺少帧数据，无法播放画面；补齐 data/frames.bin 后运行 ./badapple"
  exit 0
fi

# ---------- 4. 运行（透传命令行参数）----------
if [ "$audio_ok" -ne 1 ]; then
  warn "缺少音轨，以静音模式启动"
  exec ./badapple --no-audio "$@"
fi
exec ./badapple "$@"
