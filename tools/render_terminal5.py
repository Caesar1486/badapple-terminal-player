#!/usr/bin/env python3
"""把真实 pty 字节流重建为 1080p 画面（支持只渲一段帧）。内容全部来自真实进程输出。"""
import json, os, sys
import pyte
from PIL import Image, ImageDraw, ImageFont

W, H = 1920, 1080
IN, OUT, F0, F1 = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
CJK = "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc"
FSIZE = 27

d = json.load(open(IN))
cols, rows = d["cols"], d["rows"]
ev = [(e[0], e[1]) for e in d["events"]]

font = ImageFont.truetype(FONT, FSIZE)
cw = font.getlength("M")
lh = (H - 150.0) / rows          # 整屏 30 行必须装得下，否则片尾会被裁掉
cjk = ImageFont.truetype(CJK, int(round(lh * 0.78)))  # 中文按格高定字号，再等比放大到双格宽
ox = (W - cw * cols) / 2
oy = 70.0

def is_wide(ch):
    o = ord(ch)
    return (0x2E80 <= o <= 0x9FFF) or (0xF900 <= o <= 0xFAFF) or (0xFF00 <= o <= 0xFF60)

NAMED = {"black":(0,0,0),"red":(205,49,49),"green":(13,188,121),"brown":(229,229,16),
         "blue":(36,114,200),"magenta":(188,63,188),"cyan":(17,168,205),"white":(229,229,229),
         "brightblack":(102,102,102),"brightwhite":(255,255,255)}

def color(c, default=(196,196,196)):
    if not c or c == "default": return default
    if c in NAMED: return NAMED[c]
    if len(c) == 6:
        try: return (int(c[0:2],16), int(c[2:4],16), int(c[4:6],16))
        except ValueError: return default
    return default

cjk_cache = {}
def paste_cjk(base, px, py, ch, fill):
    """中文占两格宽、一格高，按原比例铺满格高，笔画加一点粗，缩小后不掉笔画。"""
    key = (ch, fill)
    im = cjk_cache.get(key)
    if im is None:
        box_w, box_h = int(round(2 * cw * 0.96)), int(round(lh * 0.90))
        raw = Image.new("RGBA", (box_w * 2, box_h * 2), (0, 0, 0, 0))
        ImageDraw.Draw(raw).text((box_w * 0.12, -box_h * 0.02), ch, font=cjk,
                                 fill=fill, stroke_width=1, stroke_fill=fill)
        bbox = raw.getbbox() or (0, 0, raw.width, raw.height)
        raw = raw.crop(bbox)
        raw.thumbnail((box_w, box_h), Image.LANCZOS)
        im = raw
        cjk_cache[key] = im
    base.paste(im, (int(px), int(py + (lh - im.height) / 2)), im)

screen = pyte.Screen(cols, rows)
stream = pyte.Stream(screen)
idx = 0
os.makedirs(OUT, exist_ok=True)
n = 0
for fi in range(F0, F1):
    t = fi / 30.0
    while idx < len(ev) and ev[idx][0] <= t:
        stream.feed(ev[idx][1]); idx += 1
    img = Image.new("RGB", (W, H), (0, 0, 0))
    dr = ImageDraw.Draw(img)
    for y in range(rows):
        line = screen.buffer[y]
        for x in range(cols):
            ch = line[x]
            if ch.data and ch.data != " ":
                px, py = ox + x * cw, oy + y * lh
                if is_wide(ch.data):
                    paste_cjk(img, px, py, ch.data, color(ch.fg))
                else:
                    dr.text((px, py), ch.data, font=font, fill=color(ch.fg))
    img.save(f"{OUT}/n{n:04d}.png")
    n += 1
print(OUT, n, "frames", F0, "->", F1)
