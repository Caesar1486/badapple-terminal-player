#!/usr/bin/env bash
# 视频 -> data/frames.bin / frames60.bin
# 解码交给 ffmpeg，装成 BADP 由汇编工具完成。
# 用法: bash tools/make_frames.sh <视频> [宽] [高] [帧数]
set -euo pipefail
cd "$(dirname "$0")/.."
video=${1:?用法: bash tools/make_frames.sh 源视频 [宽] [高] [帧数]}
w=${2:-80}; h=${3:-30}; n=${4:-6572}
bash tools/build_tools.sh >/dev/null
ffmpeg -v error -i "$video" -vf "scale=$w:$h:flags=area,format=gray" \
  -f rawvideo -pix_fmt gray - \
  | build/frames_pack /dev/stdin data/frames.bin "$w" "$h" "$n"
build/frames60 data/frames.bin data/frames60.bin
echo "data/frames.bin ${w}x${h} ${n} 帧；data/frames60.bin 同步生成"
