#!/usr/bin/env bash
# 拉取构建与自检要用的素材：帧数据、音轨。仓库里不放二进制，统一挂在 Release。
set -euo pipefail
cd "$(dirname "$0")/.."

URL="https://github.com/Caesar1486/badapple-terminal-player/releases/download/assets/badapple-assets.tar.gz"
SHA="5815ff5e1c4e9b77127bb0b49c6ddc14d6de885e7b0fdf9dcb05045cdd5d940c"

if [ -s data/frames.bin ] && [ -s data/frames60.bin ] && [ -s assets/audio.pcm ]; then
  echo "素材已就位"
  exit 0
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
echo "下载 $URL"
curl -fsSL --retry 2 -o "$tmp/a.tar.gz" "$URL" || { echo "下载失败，换成浏览器打开上面的地址再手动解压到仓库根目录" >&2; exit 1; }

got=$(sha256sum "$tmp/a.tar.gz" | cut -d' ' -f1)
[ "$got" = "$SHA" ] || { echo "校验不符：期望 $SHA，实际 $got" >&2; exit 1; }

tar -xzf "$tmp/a.tar.gz" -C .
echo "素材就位：data/frames.bin data/frames60.bin assets/audio.pcm"
