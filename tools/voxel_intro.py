#!/usr/bin/env python3
"""等距体素方块开场 v2：4x4 平台逐块落下 + 像素标题落位。深度排序修正遮挡。"""
import math, os, random
from PIL import Image, ImageDraw, ImageFont

W, H = 1920, 1080
FPS = 30
SECONDS = 4.6
FRAMES = int(FPS * SECONDS)
OUT = "/tmp/build/voxel_frames"

GRID = 4
BW, BH, BZ = 140, 80, 86

C_TOP = (126, 196, 92)
C_LEFT = (140, 106, 72)
C_RIGHT = (106, 78, 50)

FONT_CN = "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"
FONT_EN = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"


def iso_xy(gi, gj, ox, oy):
    return ox + (gi - gj) * BW / 2, oy + (gi + gj) * BH / 2


def draw_block(d, cx, cy, seed):
    hw, hh = BW / 2, BH / 2
    top = [(cx, cy - hh), (cx + hw, cy), (cx, cy + hh), (cx - hw, cy)]
    left = [(cx - hw, cy), (cx, cy + hh), (cx, cy + hh + BZ), (cx - hw, cy + BZ)]
    right = [(cx + hw, cy), (cx, cy + hh), (cx, cy + hh + BZ), (cx + hw, cy + BZ)]
    d.polygon(left, fill=C_LEFT)
    d.polygon(right, fill=C_RIGHT)
    d.polygon(top, fill=C_TOP)

    rnd = random.Random(seed)

    # 顶面草点：参数化限制在菱形内
    for _ in range(34):
        u = rnd.uniform(-1, 1)
        v = rnd.uniform(-1, 1)
        if abs(u) + abs(v) > 0.92:
            continue
        px, py = cx + u * hw, cy + v * hh
        dark = rnd.random() < 0.7
        c = (98, 162, 70) if dark else (158, 220, 120)
        s = 4 if rnd.random() < 0.7 else 8
        d.rectangle([px, py, px + s, py + s], fill=c)

    # 左面泥土颗粒
    for _ in range(22):
        s = rnd.random()
        t = rnd.random()
        px = cx - hw * (1 - s)
        py = cy + hh * s + t * BZ
        if px > cx - 2 and py > cy + hh:
            continue
        d.rectangle([px, py, px + 6, py + 6], fill=(120, 88, 56))
    for _ in range(18):
        s = rnd.random()
        t = rnd.random()
        px = cx + hw * s
        py = cy + hh * (1 - s) + t * BZ - hh * 0 + hh * 0
        py = cy + hh * s + t * BZ
        if py > cy + hh:
            continue
        d.rectangle([px, py, px + 6, py + 6], fill=(84, 60, 38))

    d.line([(cx - hw, cy), (cx, cy + hh)], fill=(62, 44, 28))
    d.line([(cx + hw, cy), (cx, cy + hh)], fill=(62, 44, 28))
    d.line([(cx - hw, cy), (cx, cy - hh), (cx + hw, cy)], fill=(84, 144, 62))


def ease(t):
    t = max(0.0, min(1.0, t))
    return 1 - (1 - t) ** 3


def bounce(t):
    t = max(0.0, min(1.0, t))
    if t < 0.7:
        return ease(t / 0.7)
    u = (t - 0.7) / 0.3
    return 1 - 0.05 * math.sin(math.pi * u)


def pixel_text(text, font, px=5):
    tmp = Image.new("RGBA", (1400, 340), (0, 0, 0, 0))
    ImageDraw.Draw(tmp).text((16, 16), text, font=font, fill=(255, 255, 255, 255))
    bbox = tmp.getbbox()
    tmp = tmp.crop(bbox)
    small = tmp.resize((max(1, tmp.width // px), max(1, tmp.height // px)), Image.BOX)
    return small.resize((small.width * px, small.height * px), Image.NEAREST)


def bg(d):
    for y in range(0, H, 4):
        k = y / H
        d.rectangle([0, y, W, y + 4], fill=(int(9 + 11 * k), int(12 + 15 * k), int(22 + 26 * k)))


def main():
    os.makedirs(OUT, exist_ok=True)
    f_big = ImageFont.truetype(FONT_EN, 96)
    f_mid = ImageFont.truetype(FONT_CN, 66)
    f_sml = ImageFont.truetype(FONT_CN, 32)
    f_tny = ImageFont.truetype(FONT_CN, 25)

    title = pixel_text("Bad Apple!!", f_big, 5)
    sub1 = pixel_text("终端字符动画播放器", f_mid, 4)

    t2 = Image.new("RGBA", (1500, 80), (0, 0, 0, 0))
    ImageDraw.Draw(t2).text((0, 0), "纯 C++17 手写 · 不依赖图像库 · Termux 免 Root",
                            font=f_sml, fill=(198, 212, 230, 255))
    sub2 = t2.crop(t2.getbbox())
    t3 = Image.new("RGBA", (1500, 70), (0, 0, 0, 0))
    ImageDraw.Draw(t3).text((0, 0), "忧渊 · Caesar1486/badapple-terminal-player",
                            font=f_tny, fill=(148, 166, 188, 255))
    sub3 = t3.crop(t3.getbbox())

    ox, oy = W / 2, 438
    cells = [(i, j) for i in range(GRID) for j in range(GRID)]
    heights = {}
    for c in cells:
        dd = abs(c[0] - (GRID - 1) / 2) + abs(c[1] - (GRID - 1) / 2)
        heights[c] = max(1, 3 - int(dd))
    dist = {(i, j): abs(i - (GRID - 1) / 2) + abs(j - (GRID - 1) / 2) for i, j in cells}
    blocks = [(gi, gj, lv) for (gi, gj) in cells for lv in range(heights[(gi, gj)])]
    order = sorted(blocks, key=lambda b: (b[2], dist[(b[0], b[1])], b[0]))

    for fi in range(FRAMES):
        t = fi / FPS
        img = Image.new("RGB", (W, H), (8, 10, 18))
        d = ImageDraw.Draw(img)
        bg(d)
        d.ellipse([ox - 380, oy + 150, ox + 380, oy + 350], fill=(13, 17, 28))

        for gi, gj, lv in sorted(order, key=lambda b: (b[0] + b[1], b[2])):
            cx, cy = iso_xy(gi, gj, ox, oy)
            cy -= lv * BZ
            delay = 0.15 + order.index((gi, gj, lv)) * 0.034
            p = bounce((t - delay) / 0.40)
            if p <= 0:
                continue
            draw_block(d, cx, cy - 320 * (1 - p), hash((gi, gj, lv)) & 0xffff)

        if t > 1.55:
            q = ease((t - 1.55) / 0.4)
            y = -150 + 215 * q
            img.paste(title, (int((W - title.width) / 2), int(y)), title)
        if t > 2.30:
            img.paste(sub1, (int((W - sub1.width) / 2), 884), sub1)
        if t > 3.00:
            img.paste(sub2, (int((W - sub2.width) / 2), 950), sub2)
        if t > 3.55:
            img.paste(sub3, (int((W - sub3.width) / 2), 1000), sub3)

        img.save(f"{OUT}/f{fi:04d}.png")

    print("frames:", FRAMES)


if __name__ == "__main__":
    main()
