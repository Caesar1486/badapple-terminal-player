#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""用 MoviePy 剪辑：开场白卡片 -> 终端命令回放 -> 正片动画。

片头/命令片段由 PIL 逐帧渲染为 RGB 数组，再交给 MoviePy 时间线拼接；
正片保留原音轨，前段补静音，导出 1920x1080 / 30fps / h264+aac。
"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from moviepy import (VideoFileClip, ImageSequenceClip, AudioClip,
                     concatenate_videoclips)

W, H = 1920, 1080
FPS = 30
MONO = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
CJK = "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc"

RED = (217, 80, 60)
WHITE = (235, 235, 235)
GRAY = (170, 162, 152)
GREEN = (154, 205, 50)
YELLOW = (230, 200, 110)
BG = (10, 8, 8)

f_title = ImageFont.truetype(CJK, 96, index=0)
f_sub = ImageFont.truetype(CJK, 44, index=0)
f_foot = ImageFont.truetype(CJK, 28, index=0)
f_term = ImageFont.truetype(MONO, 24)
f_cjk = ImageFont.truetype(CJK, 24, index=0)

CMD = ('cd ~ && rm -rf badapple-run badapple.zip && curl -fL -o badapple.zip '
       '"https://gh-proxy.org/https://github.com/Caesar1486/badapple-terminal-player/'
       'releases/download/v3/badapple-arm64.zip" && unzip -o badapple.zip -d badapple-run '
       '&& cd badapple-run/badapple && bash run.sh')

OUT_LINES = [
    ("# 正在下载运行包（gh-proxy 镜像）…", YELLOW),
    ("# 解压完成，进入运行目录", (150, 170, 150)),
    ("$ bash run.sh", WHITE),
    ("选择帧率：[1] 30 帧   [2] 60 帧  →  1（30 帧）", YELLOW),
    ("▶ 正在播放，即将进入正片…", RED),
]

INTRO_FRAMES = 120
TYPE_FRAMES = 180
HOLD_FRAMES = 120
TERM_FRAMES = TYPE_FRAMES + HOLD_FRAMES


def wrap_ascii(text, width=108):
    return [text[i:i + width] for i in range(0, len(text), width)]


def intro_frame(f):
    img = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(img)
    a = min(1.0, f / 30.0)
    tint = lambda c: tuple(int(v * a) for v in c)
    title, sub, foot = "Bad Apple!!", "终端字符动画播放器", \
        "忧渊 · github.com/Caesar1486/badapple-terminal-player"
    tb = d.textbbox((0, 0), title, font=f_title)
    d.text(((W - (tb[2] - tb[0])) / 2, 330), title, font=f_title, fill=tint(RED))
    sb = d.textbbox((0, 0), sub, font=f_sub)
    d.text(((W - (sb[2] - sb[0])) / 2, 480), sub, font=f_sub, fill=tint(WHITE))
    d.line((W / 2 - 220, 570, W / 2 + 220, 570), fill=tint(RED), width=3)
    fb = d.textbbox((0, 0), foot, font=f_foot)
    d.text(((W - (fb[2] - fb[0])) / 2, 630), foot, font=f_foot, fill=tint(GRAY))
    return np.array(img)


def term_frame(f):
    img = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(img)
    x, y, lh = 60, 80, 44
    k = min(len(CMD), int(len(CMD) * f / TYPE_FRAMES))
    lines = wrap_ascii(CMD[:k])
    cy = y
    d.text((x, cy), "~ $ ", font=f_term, fill=GREEN)
    px = x + d.textlength("~ $ ", font=f_term)
    d.text((px, cy), lines[0] if lines else "", font=f_term, fill=WHITE)
    cy += lh
    for ln in lines[1:]:
        d.text((x, cy), ln, font=f_term, fill=WHITE)
        cy += lh
    elapsed = f - TYPE_FRAMES
    n_out = max(0, min(len(OUT_LINES), elapsed // 24))
    for text, color in OUT_LINES[:n_out]:
        d.text((x, cy), text, font=f_cjk, fill=color)
        cy += lh
    if (f // 15) % 2 == 0:
        if n_out == 0 and lines:
            cw = d.textlength(lines[-1], font=f_term)
            d.text((x + cw, cy - lh), "█", font=f_term, fill=WHITE)
        elif n_out > 0:
            last = OUT_LINES[n_out - 1][0]
            cw = d.textlength(last, font=f_cjk)
            d.text((x + cw, cy - lh), "█", font=f_cjk, fill=WHITE)
    return np.array(img)


def silent(dur):
    return AudioClip(lambda t: [0.0, 0.0], duration=dur, fps=44100)


def main():
    ani_path = sys.argv[1]
    out_path = sys.argv[2]

    intro = [intro_frame(i) for i in range(INTRO_FRAMES)]
    term = [term_frame(i) for i in range(TERM_FRAMES)]
    print(f"  片头 {len(intro)} 帧，命令片段 {len(term)} 帧", file=sys.stderr)

    intro_clip = ImageSequenceClip(intro, fps=FPS).with_audio(
        silent(INTRO_FRAMES / FPS))
    term_clip = ImageSequenceClip(term, fps=FPS).with_audio(
        silent(TERM_FRAMES / FPS))
    ani = VideoFileClip(ani_path)

    final = concatenate_videoclips([intro_clip, term_clip, ani])
    final.write_videofile(
        out_path, fps=FPS, codec="libx264", pixel_format="yuv420p",
        audio_codec="aac", audio_bitrate="128k", preset="medium",
        logger=None, threads=2)
    print(f"✅ 成片 -> {out_path}（时长 {final.duration:.2f}s）")


if __name__ == "__main__":
    main()
