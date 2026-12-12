#!/usr/bin/env bash
# 全自动入口：检测环境 -> 安装依赖 -> 拉取素材（缺失时）-> 编译 -> 装到 ~/badapple -> 运行。
# 全程无需交互；装好后再播只需 cd ~/badapple && ./badapple
# 用法:
#   bash install.sh                 # 安装编译并以默认参数运行
#   bash install.sh --fps 60 --loop # 透传播放器参数
# 可覆盖的环境变量：
#   BADAPPLE_HOME=安装目录（默认 ~/badapple）
#   PACK_URL / DATA_URL / AUDIO_URL=自定义素材地址
set -euo pipefail
cd "$(dirname "$0")"

# ---------- 素材地址 ----------
# 素材包：zip 内带 data/frames.bin 与四条 MP3 音轨；优先于单文件地址。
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

# 下载地址：直链失败时逐个走加速镜像。代理前缀可整体覆盖。
PROXY_LIST=(
  "https://gh-proxy.org/"
  "https://gh-proxy.com/"
  "https://api.gitproxy.dev/github.com/"
)

# 断点续传式下载：先直链，失败再走镜像；单次 curl 内部重试，外层最多 5 轮
download() { # $1=地址  $2=输出文件
  local url="$1" out="$2" n=0 proxy
  local urls=("$url")
  for proxy in "${PROXY_LIST[@]}"; do
    if [[ "$proxy" == *github.com/ ]]; then
      urls+=("${proxy}${url#https://github.com/}")
    else
      urls+=("${proxy}${url}")
    fi
  done
  while [ "$n" -lt 5 ]; do
    local u
    for u in "${urls[@]}"; do
      if curl -fL --retry 8 --retry-delay 3 --retry-all-errors \
               --speed-time 60 --speed-limit 1024 \
               -C - -o "$out" "$u"; then
        return 0
      fi
    done
    n=$((n + 1))
    warn "网速偏慢或连接中断，续传重试 ${n}/5 …"
    sleep 3
  done
  return 1
}

# ---------- 1. 检测包管理器并安装依赖 ----------
CXX=""
if command -v pkg >/dev/null 2>&1; then
  info "检测到 Termux，安装编译工具与基础音频后端…"
  pkg update -y
  pkg install -y clang curl unzip
  # Termux 的 aplay 打不开声卡，mpv 走 OpenSL ES 才真能出声
  if ! pkg install -y mpv 2>/dev/null; then
    warn "mpv 安装失败，先按静音继续装，装好后 pkg install mpv 即可出声"
  fi
  CXX=clang++
elif command -v apt-get >/dev/null 2>&1; then
  info "检测到 Debian/Ubuntu，安装编译工具与基础音频后端…"
  sudo apt-get update -y
  sudo apt-get install -y g++ curl unzip alsa-utils
  if ! sudo apt-get install -y ffmpeg 2>/dev/null; then
    warn "ffmpeg 安装失败，先按静音继续装"
  fi
  CXX=g++
else
  die "未识别的包管理器，请手动安装 C++17 编译器、curl、unzip；音频后端按平台自选（Termux: mpv，桌面: aplay/ffplay）"
fi
command -v "$CXX" >/dev/null 2>&1 || die "编译器 $CXX 不可用"
ok "编译器: ${CXX}"

# ---------- 2. 拉取缺失素材 ----------
mkdir -p data assets

# 已装过一次的话直接复用 ~/badapple 里的素材，避免重复下载
DEST="${BADAPPLE_HOME:-$HOME/badapple}"
mkdir -p "$DEST/data" "$DEST/assets"
[ -s "$DEST/data/frames.bin" ] && cp -f "$DEST/data/frames.bin" data/frames.bin 2>/dev/null || true
[ -s "$DEST/assets/audio.wav" ] && cp -f "$DEST/assets/audio.wav" assets/audio.wav 2>/dev/null || true
for f in "$DEST"/assets/audio_*.mp3; do
  [ -s "$f" ] && cp -f "$f" assets/ 2>/dev/null || true
done

# 素材包优先：帧数据或任一音轨缺失时，下载整包解压（包内带 frames.bin 与四条 MP3）
PACK_TRACKS=(audio_30.mp3 audio_60.mp3 audio_120.mp3 audio_240.mp3)
need_pack=0
[ ! -s data/frames.bin ] && need_pack=1
for a in "${PACK_TRACKS[@]}"; do [ ! -s "assets/$a" ] && need_pack=1; done
if [ -n "$PACK_URL" ] && [ "$need_pack" -eq 1 ]; then
  info "下载素材包（断线会自动续传）…"
  # 临时目录：优先 $TMPDIR（Termux 的 /tmp 只读），不可写则退回当前目录
  pack_dir="${TMPDIR:-/tmp}"
  { [ -d "$pack_dir" ] && [ -w "$pack_dir" ]; } || pack_dir="$(pwd)"
  pack_tmp="$(mktemp "$pack_dir/ba_pack.XXXXXX.zip")"
  # 续传仍失败，或包体不完整，就重来一次全新下载
  if ! download "$PACK_URL" "$pack_tmp" || ! unzip -t -q "$pack_tmp" >/dev/null 2>&1; then
    rm -f "$pack_tmp"
    pack_tmp="$(mktemp "$pack_dir/ba_pack.XXXXXX.zip")"
    if ! download "$PACK_URL" "$pack_tmp" || ! unzip -t -q "$pack_tmp" >/dev/null 2>&1; then
      rm -f "$pack_tmp"
      die "素材包下载失败，请检查网络后重跑同一条命令"
    fi
  fi
  unzip -o -q "$pack_tmp" -d .
  rm -f "$pack_tmp"
  ok "素材包解压完成"
fi

# 个别音轨仍缺时单独补下（比整包省流量）
TRACK_BASE="${TRACK_BASE:-https://github.com/Caesar1486/badapple-terminal-player/releases/download/v1}"
for a in "${PACK_TRACKS[@]}"; do
  if [ ! -s "assets/$a" ]; then
    info "补下载 $a…"
    download "$TRACK_BASE/$a" "assets/$a" || warn "缺少 $a，该帧率会用默认音轨同步变速"
  fi
done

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
  download "$2" "$1" || return 1
  ok "$3 下载完成"
}

data_ok=0; audio_ok=0
fetch data/frames.bin "$DATA_URL" "帧数据" && data_ok=1 || true
# 音轨以 mp3 为主（体积小、网络差也下得动）；WAV 仅在显式配置 AUDIO_URL 时拉取
for a in audio_30.mp3 audio_60.mp3 audio_120.mp3 audio_240.mp3; do
  if [ -s "assets/$a" ]; then audio_ok=1; fi
done
if [ -n "$AUDIO_URL" ]; then
  fetch assets/audio.wav "$AUDIO_URL" "WAV 音轨" && audio_ok=1 || true
fi

# ---------- 3. 编译 ----------
info "编译播放器…"
"$CXX" -std=c++17 -O2 -Wall -Wextra -Wpedantic src/main.cpp -o badapple
ok "编译完成: ./badapple"

if [ "$data_ok" -ne 1 ]; then
  warn "缺少帧数据，无法播放画面；补齐 data/frames.bin 后运行 ./badapple"
  exit 0
fi

# ---------- 4. 装到固定目录，避免每次重下素材 ----------
mkdir -p "$DEST/data" "$DEST/assets"
cp -f badapple "$DEST/badapple"
chmod +x "$DEST/badapple"
cmp -s data/frames.bin "$DEST/data/frames.bin" 2>/dev/null || cp -f data/frames.bin "$DEST/data/frames.bin"
for f in assets/audio_*.mp3; do
  [ -s "$f" ] || continue
  cmp -s "$f" "$DEST/assets/$(basename "$f")" 2>/dev/null || cp -f "$f" "$DEST/assets/"
done
if [ -s assets/audio.wav ]; then
  cmp -s assets/audio.wav "$DEST/assets/audio.wav" 2>/dev/null || cp -f assets/audio.wav "$DEST/assets/audio.wav"
fi
ok "安装位置: $DEST"

# ---------- 5. 运行（透传命令行参数）----------
cd "$DEST"
info "下次播放: cd $DEST && ./badapple"
info "启动后会先让你选 30 / 60 / 120 / 240 帧，音轨跟着换；也可直接 ./badapple --fps 60"
if [ "$audio_ok" -ne 1 ]; then
  warn "缺少音轨，以静音模式启动"
  exec "$DEST/badapple" --no-audio "$@"
fi
exec "$DEST/badapple" "$@"
