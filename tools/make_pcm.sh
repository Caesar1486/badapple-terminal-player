#!/usr/bin/env bash
# 把 mp3 转成播放器直推的裸 PCM（s16le / 立体声 / 44100）。
# 汇编里不做解码，播放器只负责把 PCM 送给声卡。
set -euo pipefail
cd "$(dirname "$0")/.."

fps="${1:-30}"
ffmpeg -y -v error -i "assets/audio_${fps}.mp3" -f s16le -ac 2 -ar 44100 "assets/audio_${fps}.pcm"
ls -l "assets/audio_${fps}.pcm"
