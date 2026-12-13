#!/usr/bin/env python3
"""把真实录制的字节流用 pyte 重建成终端屏幕，再逐帧画成 1920x1080 PNG。
画面内容 100% 来自真实进程输出，这里只负责把字符画出来。
"""
import os
os.chdir("/home/user/Doubao/chats/38459872431569922/badapple-cpp")
import json, os, sys
import numpy as np
import pyte
from PIL import Image, ImageDraw, ImageFont

W, H = 1920, 1080
IN = "build/cut/real_rec4/events.json"
OUT = "build/cut/real_frames4"
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
FSIZE = 33

d = json.load(open(IN))
cols, rows = d["cols"], d["rows"]
ev = [(e[0], e[1].encode()) for e in d["events"]]
total = ev[-1][0]

font = ImageFont.truetype(FONT, FSIZE)
CJK_FONT = "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc"
cjk = ImageFont.truetype(CJK_FONT, FSIZE + 2)

def is_wide(ch):
    o = ord(ch)
    return (0x2E80 <= o <= 0x9FFF) or (0xF900 <= o <= 0xFAFF) or (0xFF00 <= o <= 0xFF60)
cw = font.getlength("M")
lh = 36.0
ox = (W - cw * cols) / 2
oy = H * 0.40   # 单行提示符落在画面偏中处，别挤在最上沿

NAMED = {"black": (0, 0, 0), "red": (205, 49, 49), "green": (13, 188, 121),
         "brown": (229, 229, 16), "blue": (36, 114, 200), "magenta": (188, 63, 188),
         "cyan": (17, 168, 205), "white": (229, 229, 229),
         "brightblack": (102, 102, 102), "brightwhite": (255, 255, 255)}


def color(c, default=(196, 196, 196)):
    if not c or c == "default":
        return default
    if c in NAMED:
        return NAMED[c]
    if len(c) == 6:
        try:
            return (int(c[0:2], 16), int(c[2:4], 16), int(c[4:6], 16))
        except ValueError:
            return default
    return default


screen = pyte.Screen(cols, rows)
stream = pyte.Stream(screen)
idx = 0
os.makedirs(OUT, exist_ok=True)

n_frames = int(total * 30)
for fi in range(n_frames):
    t = fi / 30.0
    while idx < len(ev) and ev[idx][0] <= t:
        stream.feed(ev[idx][1].decode("utf-8", "replace"))
        idx += 1
    img = Image.new("RGB", (W, H), (0, 0, 0))
    dr = ImageDraw.Draw(img)
    buf = screen.buffer
    for y in range(rows):
        line = buf[y]
        for x in range(cols):
            ch = line[x]
            if ch.data and ch.data != " ":
                if is_wide(ch.data):
                    dr.text((ox + x * cw, oy + y * lh), ch.data, font=cjk,
                            fill=color(ch.fg))
                else:
                    dr.text((ox + x * cw, oy + y * lh), ch.data, font=font,
                            fill=color(ch.fg))
    a = 1.0
    if fi < 10:
        a = fi / 10.0
    elif fi > n_frames - 14:
        a = max(0.0, (n_frames - fi) / 14.0)
    if a < 1.0:
        img = Image.fromarray((np.array(img).astype(np.float32) * a).astype(np.uint8))
    img.save(f"{OUT}/f{fi:04d}.png")
print("frames:", n_frames, "duration:", total)
