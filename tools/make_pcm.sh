#!/usr/bin/env bash
# 把 mp3 转成播放器直推的裸 PCM（s16le / 单声道 / 24000）。
# 汇编里不做解码；安卓端再按 48k 立体声写给 AAudio。
set -euo pipefail
cd "$(dirname "$0")/.."

fps="${1:-30}"
ffmpeg -y -v error -i "assets/audio_${fps}.mp3" -f s16le -ac 1 -ar 24000 "assets/audio_${fps}.pcm"
ls -l "assets/audio_${fps}.pcm"
