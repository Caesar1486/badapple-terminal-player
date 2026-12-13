#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""片头卡、终端启动段、片尾卡，输出 1080p30 无音轨 mp4。"""
import subprocess, sys
from PIL import Image, ImageDraw, ImageFont

W, H = 1920, 1080
MONO = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"
MONOR = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
CJK = "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc"
CJKB = "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"

WARM = (251, 243, 226)
DIM = (120, 104, 92)
RED = (181, 70, 46)
AMBER = (232, 176, 106)
GRAY = (150, 138, 128)

CELL_W, CELL_H = 23, 32
X0 = (W - 80 * CELL_W) // 2
Y0 = 24
CELLF = ImageFont.truetype(MONO, 36)
CJKF = ImageFont.truetype(CJK, 36)


def draw_cell(dr, img, x, y, ch, fill):
    px = X0 + x * CELL_W
    py = Y0 + y * CELL_H
    wide = ord(ch) > 0x2E80
    if wide:
        img.paste(_cjk(ch, fill), (px, py))
    else:
        dr.text((px + CELL_W / 2, py + CELL_H / 2 - 1), ch, font=CELLF, fill=fill, anchor="mm")


_cjkc = {}
def _cjk(ch, fill):
    key = (ch, fill)
    im = _cjkc.get(key)
    if im is None:
        im = Image.new("RGB", (CELL_W * 2, CELL_H), (0, 0, 0))
        ImageDraw.Draw(im).text((CELL_W, CELL_H / 2 - 1), ch, font=CJKF, fill=fill, anchor="mm")
        _cjkc[key] = im
    return im


def put_line(dr, img, y, text, fill, x_start=0):
    x = x_start
    for ch in text:
        if ch == ' ':
            x += 1
            continue
        draw_cell(dr, img, x, y, ch, fill)
        x += 2 if ord(ch) > 0x2E80 else 1


def write(path, frames_fn, nframes, fps=30):
    cmd = ["ffmpeg", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}",
           "-r", str(fps), "-i", "-", "-c:v", "libx264", "-preset", "veryfast",
           "-crf", "17", "-pix_fmt", "yuv420p", path]
    p = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.DEVNULL,
                         stderr=subprocess.DEVNULL)
    for i in range(nframes):
        p.stdin.write(frames_fn(i).tobytes())
    p.stdin.close()
    p.wait()


def card(title, sub, foot, path, secs=4.0, title_size=132):
    f1 = ImageFont.truetype(MONO, title_size)
    f2 = ImageFont.truetype(CJKB, 40)
    f3 = ImageFont.truetype(MONO, 26)

    def fn(i):
        img = Image.new("RGB", (W, H), (0, 0, 0))
        dr = ImageDraw.Draw(img)
        a = min(1.0, i / 12.0)
        def mix(c):
            return tuple(int(v * a) for v in c)
        dr.text((W / 2, H / 2 - 90), title, font=f1, fill=mix(WARM), anchor="mm")
        dr.text((W / 2, H / 2 + 30), sub, font=f2, fill=mix(AMBER), anchor="mm")
        if foot:
            dr.text((W / 2, H / 2 + 110), foot, font=f3, fill=mix(DIM), anchor="mm")
        return img
    write(path, fn, int(secs * 30))


def terminal(path, secs=10.0):
    n = int(secs * 30)
    cmd1 = "cd ~/badapple"
    cmd2 = "./badapple_arm64"
    menu = [
        (6, "BAD APPLE!!", WARM),
        (8, "3:39   6572 帧   80×30", GRAY),
        (9, "----------------------", RED),
        (11, "> 1  30 fps", AMBER),
        (12, "  2  60 fps", WARM),
        (13, "  3  退出", WARM),
        (15, "↑ ↓ 选择    Enter 开始", DIM),
    ]
    type1 = 26          # 0.87s
    type2 = 60          # 2.0s
    enter = 70
    menu_on = 78
    press = 190         # 选中回车
    fade = 250

    def fn(i):
        img = Image.new("RGB", (W, H), (0, 0, 0))
        dr = ImageDraw.Draw(img)
        if i < menu_on:
            put_line(dr, img, 0, "$ ", AMBER, 0)
            if i < type1:
                s = cmd1[: max(0, i - 2)]
            else:
                s = cmd1
            put_line(dr, img, 0, s, WARM, 2)
            if i >= type1 + 2:
                put_line(dr, img, 1, "$ ", AMBER, 0)
                t = min(len(cmd2), max(0, i - type1 - 2))
                put_line(dr, img, 1, cmd2[:t], WARM, 2)
                if t < len(cmd2) or i < enter:
                    pass
            if i >= enter:
                put_line(dr, img, 2, "下 载 ..." if False else "", WARM, 0)
            # 光标
            if (i // 15) % 2 == 0:
                if i < type1:
                    cx = 2 + len(cmd1[: max(0, i - 2)])
                    cy = 0
                else:
                    cx = 2 + (min(len(cmd2), max(0, i - type1 - 2)))
                    cy = 1
                draw_cell(dr, img, cx, cy, "█", WARM)
        else:
            k = i - menu_on
            a = 1.0
            if i >= fade:
                a = max(0.0, 1.0 - (i - fade) / max(1, (n - fade)))
            for y, text, col in menu:
                c = tuple(int(v * a) for v in col)
                if y == 11 and i >= press:
                    c = tuple(min(255, int(v * a)) for v in col)
                put_line(dr, img, y, text, c, 4)
        return img
    write(path, fn, n)


def outro_card(path, secs=6.0):
    f1 = ImageFont.truetype(CJKB, 96)
    f2 = ImageFont.truetype(CJKB, 46)
    f3 = ImageFont.truetype(MONO, 24)
    f4 = ImageFont.truetype(CJKB, 40)

    def fn(i):
        img = Image.new("RGB", (W, H), (0, 0, 0))
        dr = ImageDraw.Draw(img)
        a = min(1.0, i / 14.0)
        def mix(c):
            return tuple(int(v * a) for v in c)
        dr.text((W / 2, H / 2 - 110), "感谢观看", font=f1, fill=mix(WARM), anchor="mm")
        dr.text((W / 2, H / 2 + 10), "一键三连", font=f2, fill=mix(AMBER), anchor="mm")
        dr.text((W / 2, H / 2 + 92), "忧渊", font=f4, fill=mix(AMBER), anchor="mm")
        dr.text((W / 2, H / 2 + 168), "github.com/Caesar1486/badapple-terminal-player",
                font=f3, fill=mix(DIM), anchor="mm")
        return img
    write(path, fn, int(secs * 30))


if __name__ == "__main__":
    card("BAD APPLE!!", "3:39    6572 帧    80×30", "",
         "build/v16_card.mp4", 4.0)
    terminal("build/v16_term.mp4", 10.0)
    outro_card("build/v16_outro.mp4", 6.0)
    print("cards ok")
