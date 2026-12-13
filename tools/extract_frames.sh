#!/usr/bin/env bash
# PNG 序列（或任意 ffmpeg 认的图像）-> data/frames.bin
# 用法: bash tools/extract_frames.sh <序列，如 frames/%04d.png> [宽] [高] [帧数] [帧率]
set -euo pipefail
cd "$(dirname "$0")/.."
seq=${1:?用法: bash tools/extract_frames.sh "frames/%04d.png" [宽] [高] [帧数] [帧率]}
w=${2:-80}; h=${3:-30}; n=${4:-6572}; fps=${5:-30}
bash tools/build_tools.sh >/dev/null
ffmpeg -v error -framerate "$fps" -i "$seq" -vf "scale=$w:$h:flags=area,format=gray" \
  -f rawvideo -pix_fmt gray - \
  | build/frames_pack /dev/stdin data/frames.bin "$w" "$h" "$n"
build/frames60 data/frames.bin data/frames60.bin
echo "data/frames.bin ${w}x${h} ${n} 帧；data/frames60.bin 同步生成"
