#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""引流版成片：冷开场钩子 -> 开场白 -> 命令回放 -> 正片 -> 片尾署名。

环境：Python 3.12 / MoviePy 2.1.2 / ffmpeg；1920x1080, 30fps, h264+aac。
正片保留原音轨，其余段落补静音。
"""
import glob
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from moviepy import (VideoFileClip, ImageClip, ImageSequenceClip,
                     AudioClip, concatenate_videoclips)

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

f_title = ImageFont.truetype(CJK, 92, index=0)
f_sub = ImageFont.truetype(CJK, 42, index=0)
f_foot = ImageFont.truetype(CJK, 28, index=0)
f_term = ImageFont.truetype(MONO, 40)
f_out_log = ImageFont.truetype(CJK, 32, index=0)
f_ui = ImageFont.truetype(MONO, 22)
f_ui_cjk = ImageFont.truetype(CJK, 22, index=0)
f_cjk = ImageFont.truetype(CJK, 24, index=0)
f_out1 = ImageFont.truetype(CJK, 64, index=0)
f_out2 = ImageFont.truetype(CJK, 40, index=0)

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

INTRO_FRAMES = 90
TYPE_FRAMES = 150
HOLD_FRAMES = 90
TERM_FRAMES = TYPE_FRAMES + HOLD_FRAMES
OUTRO_FRAMES = 90


def wrap_ascii(text, width=108):
    return [text[i:i + width] for i in range(0, len(text), width)]


def center(d, xy, text, font, fill):
    b = d.textbbox((0, 0), text, font=font)
    d.text(((W - (b[2] - b[0])) / 2, xy), text, font=font, fill=fill)


def intro_frame(f):
    img = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(img)
    a = min(1.0, f / 20.0)
    tint = lambda c: tuple(int(v * a) for v in c)
    center(d, 300, "Bad Apple!!", f_title, tint(RED))
    center(d, 450, "终端字符动画播放器", f_sub, tint(WHITE))
    d.line((W / 2 - 220, 540, W / 2 + 220, 540), fill=tint(RED), width=3)
    center(d, 600, "一行命令，在手机终端重播整支曲子", f_foot, tint(GRAY))
    center(d, 660, "忧渊 · github.com/Caesar1486/badapple-terminal-player", f_foot, tint(GRAY))
    return np.array(img)


PANEL = (150, 96, 1770, 902)
CHROME = 58
BAR = 42
PAD = 52


def term_frame(f):
    img = Image.new("RGB", (W, H), BG)
    lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    x0, y0, x1, y1 = PANEL
    d.rounded_rectangle([x0, y0, x1, y1], 16, fill=(14, 12, 13, 255),
                        outline=(46, 40, 38, 255), width=2)
    d.rounded_rectangle([x0, y0, x1, y0 + CHROME], 16, fill=(25, 21, 22, 255))
    d.rectangle([x0, y0 + CHROME - 18, x1, y0 + CHROME], fill=(25, 21, 22, 255))
    for i, c in enumerate(((126, 58, 52), (128, 104, 52), (62, 104, 62))):
        cx = x0 + 38 + i * 30
        d.ellipse([cx, y0 + 22, cx + 16, y0 + 38], fill=c + (255,))
    d.text((x0 + 150, y0 + 22), "termux  ·  bash", font=f_ui, fill=(176, 166, 156, 255))
    d.text((x1 - 210, y0 + 22), "80x30  grid", font=f_ui, fill=(104, 98, 92, 255))
    img = Image.alpha_composite(img.convert("RGBA"), lay).convert("RGB")
    d = ImageDraw.Draw(img)

    ix = x0 + PAD
    iy = y0 + CHROME + 38
    lh = 58
    ncols = int((x1 - x0 - PAD * 2) / d.textlength("M", font=f_term))

    k = min(len(CMD), int(len(CMD) * f / TYPE_FRAMES))
    lines = wrap_ascii(CMD[:k], ncols)
    cy = iy
    if lines:
        d.text((ix, cy), "~ $ ", font=f_term, fill=GREEN)
        px = ix + d.textlength("~ $ ", font=f_term)
        d.text((px, cy), lines[0], font=f_term, fill=WHITE)
        cy += lh
        for ln in lines[1:]:
            d.text((ix, cy), ln, font=f_term, fill=WHITE)
            cy += lh

    elapsed = f - TYPE_FRAMES
    n_out = max(0, min(len(OUT_LINES), elapsed // 16))
    for text, color in OUT_LINES[:n_out]:
        d.text((ix, cy), text, font=f_out_log, fill=color)
        cy += lh

    if (f // 15) % 2 == 0:
        if n_out == 0 and lines:
            cw = d.textlength(lines[-1], font=f_term)
            d.text((ix + cw, cy - lh), "█", font=f_term, fill=(235, 235, 235))
        elif n_out > 0:
            cw = d.textlength(OUT_LINES[n_out - 1][0], font=f_out_log)
            d.text((ix + cw, cy - lh), "█", font=f_out_log, fill=(235, 235, 235))

    # 底部状态条
    d.rectangle([x0 + 2, y1 - BAR, x1 - 2, y1 - 2], fill=(20, 18, 19))
    d.text((ix, y1 - BAR + 11), "~/badapple-run/badapple", font=f_ui, fill=(140, 132, 124))
    d.text((x1 - 96 - d.textlength("30 fps  ·  字符网格 80x30", font=f_ui_cjk),
               y1 - BAR + 11), "30 fps  ·  字符网格 80x30", font=f_ui_cjk,
           fill=(140, 132, 124))

    # 打字完成后的说明字幕
    if f > 172:
        a = min(1.0, (f - 172) / 14)
        col = tuple(int(v * a) for v in (168, 160, 152))
        center(d, 984, "整段就这一行命令 · 复制进 Termux 回车即可", f_out_log, col)

    # 段落淡入淡出
    a = 1.0
    if f < 12:
        a = f / 12
    elif f > TERM_FRAMES - 10:
        a = max(0.0, (TERM_FRAMES - f) / 10)
    if a < 1.0:
        img = Image.fromarray((np.array(img).astype(np.float32) * a).astype(np.uint8))
    return np.array(img)


def outro_frame(f):
    img = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(img)
    center(d, 330, "先到这", f_out1, RED)
    center(d, 470, "忧渊", f_out2, WHITE)
    center(d, 560, "github.com/Caesar1486/badapple-terminal-player", f_foot, GRAY)
    if (f // 20) % 2 == 0:
        center(d, 660, "代码在 GitHub，Star 随手点一下", f_foot, GRAY)
    return np.array(img)


def silent(dur):
    return AudioClip(lambda t: [0.0, 0.0], duration=dur, fps=44100)


def main():
    ani_path, out_path = sys.argv[1], sys.argv[2]
    hook_paths = sorted(glob.glob("/tmp/hook/h*.png"))

    hook_clips = [ImageClip(p).with_duration(2.0 / len(hook_paths))
                  for p in hook_paths]
    hook = concatenate_videoclips(hook_clips)
    intro = ImageSequenceClip([intro_frame(i) for i in range(INTRO_FRAMES)], fps=FPS)
    term = ImageSequenceClip([term_frame(i) for i in range(TERM_FRAMES)], fps=FPS)
    ani = VideoFileClip(ani_path)
    outro = ImageSequenceClip([outro_frame(i) for i in range(OUTRO_FRAMES)], fps=FPS)

    hook = hook.with_audio(silent(2.0))
    intro = intro.with_audio(silent(INTRO_FRAMES / FPS))
    term = term.with_audio(silent(TERM_FRAMES / FPS))
    outro = outro.with_audio(silent(OUTRO_FRAMES / FPS))

    final = concatenate_videoclips([hook, intro, term, ani, outro])
    final.write_videofile(
        out_path, fps=FPS, codec="libx264", pixel_format="yuv420p",
        audio_codec="aac", audio_bitrate="128k", preset="medium",
        logger=None, threads=2)
    print(f"✅ 引流版成片 -> {out_path}（时长 {final.duration:.2f}s）")


if __name__ == "__main__":
    main()
