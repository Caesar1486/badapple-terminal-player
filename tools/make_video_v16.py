#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""按 aarch64 汇编版 v16 的渲染规则，把 frames.bin 逐帧画成 1080p 视频（裸流管道给 ffmpeg）。"""
import struct, subprocess, sys, os
from PIL import Image, ImageDraw, ImageFont

CW_G, CH_G = 80, 30
W, H = 1920, 1080
CELL_W, CELL_H = 23, 32
X0 = (W - CW_G * CELL_W) // 2
Y0 = 24

LUT = [(59,10,10),(122,31,31),(181,70,46),(217,130,74),(232,176,106),(242,217,168),(251,243,226)]
HUD_ON = (232,176,106)
HUD_OFF = (74,42,30)

GH = ["xXnx", "nt+n", "+t:+", ":.-:", ".`'."]
CHARS = set("".join(GH)) | set("*. ")

FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"
if not os.path.exists(FONT):
    FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
F = ImageFont.truetype(FONT, 36)
HUD_F = ImageFont.truetype(FONT, 30)

_cache = {}
def glyph_img(ch, rgb):
    key = (ch, rgb)
    im = _cache.get(key)
    if im is None:
        im = Image.new("RGB", (CELL_W, CELL_H), (0, 0, 0))
        ImageDraw.Draw(im).text((CELL_W / 2, CELL_H / 2 - 1), ch, font=F, fill=rgb, anchor="mm")
        _cache[key] = im
    return im


def frame_lines(idx, lum):
    """返回 (字符行列表, 颜色档列表, hud 比例) —— 与汇编 build_lum + rf_emit_glyph 同规则。"""
    rows = []
    for y in range(CH_G):
        base = y * CW_G
        line = []
        for x in range(CW_G):
            v = lum[base + x]
            l = v if x == 0 else lum[base + x - 1]
            r = v if x == CW_G - 1 else lum[base + x + 1]
            u = v if y == 0 else lum[base - CW_G + x]
            d = v if y == CH_G - 1 else lum[base + CW_G + x]
            g = max(abs(v - l), abs(v - r), abs(v - u), abs(v - d))
            if g >= 45 and v >= 110:
                line.append('*' if v >= 180 else '+')
                continue
            ph = (x * 7 + y * 13) & 3
            if v >= 195: c = GH[0][ph]
            elif v >= 155: c = GH[1][ph]
            elif v >= 115: c = GH[2][ph]
            elif v >= 75: c = GH[3][ph]
            elif v >= 35: c = GH[4][ph]
            elif v >= 8: c = '.'
            else: c = ' '
            line.append(c)
        rows.append(line)
    return rows


def draw_frame(idx, lum, count):
    img = Image.new("RGB", (W, H), (0, 0, 0))
    rows = frame_lines(idx, lum)
    for y, line in enumerate(rows):
        py = Y0 + y * CELL_H
        for x, ch in enumerate(line):
            if ch == ' ':
                continue
            v = lum[y * CW_G + x]
            bucket = (v * 7) >> 8
            if bucket > 6: bucket = 6
            img.paste(glyph_img(ch, LUT[bucket]), (X0 + x * CELL_W, py))
    # 进度线
    avail = CW_G - 1
    filled = (idx * avail) // count if count else 0
    if filled > avail: filled = avail
    dr = ImageDraw.Draw(img)
    y = Y0 + (CH_G + 1) * CELL_H
    for x in range(avail):
        dr.text((X0 + x * CELL_W + CELL_W / 2, y + CELL_H / 2 - 1),
                "━" if x < filled else "─", font=HUD_F,
                fill=HUD_ON if x < filled else HUD_OFF, anchor="mm")
    return img


def main(out_mp4, f0=0, f1=None, count=6572):
    data = open("data/frames.bin", "rb").read()
    fsz = CW_G * CH_G
    total = (len(data) - 14) // fsz
    if f1 is None or f1 > total: f1 = total
    cmd = ["ffmpeg", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}",
           "-r", "30", "-i", "-", "-c:v", "libx264", "-preset", "veryfast", "-crf", "17",
           "-pix_fmt", "yuv420p", "-movflags", "+faststart", out_mp4]
    p = subprocess.Popen(cmd, stdin=subprocess.PIPE)
    for i in range(f0, f1):
        lum = data[14 + i * fsz: 14 + (i + 1) * fsz]
        img = draw_frame(i, lum, count)
        p.stdin.write(img.tobytes())
        if (i - f0) % 300 == 0:
            print("frame", i, flush=True)
    p.stdin.close()
    p.wait()
    print("done", out_mp4, f0, f1)


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "build/v16_body.mp4"
    a = int(sys.argv[2]) if len(sys.argv) > 2 else 0
    b = int(sys.argv[3]) if len(sys.argv) > 3 else None
    main(out, a, b)
