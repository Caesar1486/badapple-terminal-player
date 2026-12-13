#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""nyancat 官方 12 帧数据 -> 1080p 开场（像素块，从右侧滑入，尾段淡出）。"""
import re, subprocess, os
from PIL import Image, ImageDraw

W, H = 1920, 1080
CELL = 26
GW, GH = 64, 64
PW, PH = GW * CELL, GH * CELL          # 1024 x 1024
PY0 = (H - PH) // 2

PAL256 = {
    17: (0, 0, 95), 231: (255, 255, 255), 16: (0, 0, 0), 230: (255, 255, 215),
    175: (215, 135, 175), 162: (215, 0, 135), 196: (255, 0, 0), 214: (255, 175, 0),
    226: (255, 255, 0), 118: (135, 255, 0), 33: (0, 135, 255), 19: (0, 0, 175),
    240: (88, 88, 88),
}
CH2COLOR = {
    ',': 17, '.': 231, "'": 16, '@': 230, '$': 175, '-': 162, '>': 196,
    '&': 214, '+': 226, '#': 118, '=': 33, ';': 19, '*': 240, '%': 175,
}

SRC = os.path.join(os.path.dirname(__file__), "..", "assets", "nyan", "animation.c")


def load_frames():
    s = open(SRC).read()
    raw = re.findall(r"const char \* frame\d+\[\] = \{(.*?)\};", s, re.S)
    frames = []
    for f in raw:
        rows = re.findall(r'"([^"]*)"', f)
        frames.append(rows)
    return frames


def frame_image(rows):
    img = Image.new("RGB", (PW, PH), PAL256[17])
    px = img.load()
    for y, row in enumerate(rows[:GH]):
        for x, ch in enumerate(row[:GW]):
            c = PAL256[CH2COLOR.get(ch, 16)]
            for dy in range(CELL):
                base = py = y * CELL + dy
                for dx in range(CELL):
                    px[x * CELL + dx, base] = c
    return img


def add_crt(img):
    """每三行压一条极淡扫描线，四角轻微压暗。"""
    px = img.load()
    for y in range(PH):
        if y % 3 == 2:
            for x in range(PW):
                r, g, b = px[x, y]
                px[x, y] = (int(r * 0.90), int(g * 0.90), int(b * 0.90))
    return img


def main(out, fps=30):
    frames = load_frames()
    imgs = [add_crt(frame_image(r)) for r in frames]
    n = 98                       # 3.27s
    slide = 58                   # 前 1.93s 滑入
    start_x, end_x = W, (W - PW) // 2
    fade0 = 86                   # 最后 0.4s 淡出

    cmd = ["ffmpeg", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}",
           "-r", str(fps), "-i", "-", "-c:v", "libx264", "-preset", "veryfast",
           "-crf", "17", "-pix_fmt", "yuv420p", out]
    p = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.DEVNULL,
                         stderr=subprocess.DEVNULL)
    for i in range(n):
        fi = (i // 3) % len(imgs)      # nyancat 约 90ms 一帧
        img = Image.new("RGB", (W, H), PAL256[17])
        if i < slide:
            t = i / (slide - 1)
            ease = 1 - (1 - t) ** 3
            x = int(start_x + (end_x - start_x) * ease)
        else:
            x = end_x
        img.paste(imgs[fi], (x, PY0))
        if i >= fade0:
            k = 1.0 - (i - fade0) / max(1, n - fade0)
            img = Image.eval(img, lambda v, k=k: int(v * k))
        p.stdin.write(img.tobytes())
    p.stdin.close()
    p.wait()
    print("nyan ok", out, n)


if __name__ == "__main__":
    main("build/v16_nyan.mp4")
