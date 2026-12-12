#!/usr/bin/env python3
"""混合层次感开场：字符背景层 -> 自绘等距方块底座层 -> 立体像素标题层。

三层叠加制造纵深：
  后层：自有正片帧的字符网格负形剪影（assets/terminal-hero.png），压暗做底。
  中层：代码逐帧绘制的等距小立方体，从上方错峰砸落堆叠成标题底座。
  前层：立体像素标题分层落位。
所有几何方块与文字均为程序化绘制，非 AI 文生图；不使用任何 MC 贴图/模型/录屏。
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W, H = 1920, 1080
FPS = 30
SECONDS = 4.2
FRAMES = int(FPS * SECONDS)
OUT = "/tmp/build/hybrid_frames"
HERO = os.path.join(os.path.dirname(__file__), "..", "assets", "terminal-hero.png")

FONT_CN = "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"
FONT_EN = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"

# 方块配色（终端红黑基调，中性灰阶，不使用 MC 经典草绿/土棕）
CUBE_TOP = (176, 66, 60)
CUBE_LEFT = (108, 44, 42)
CUBE_RIGHT = (62, 30, 30)
CUBE_TOP_G = (120, 116, 110)
CUBE_LEFT_G = (78, 76, 72)
CUBE_RIGHT_G = (44, 43, 41)


def ease(t):
    t = max(0.0, min(1.0, t))
    return 1 - (1 - t) ** 3


def bounce(t):
    t = max(0.0, min(1.0, t))
    if t < 0.7:
        return ease(t / 0.7)
    u = (t - 0.7) / 0.3
    return 1 - 0.05 * np.sin(np.pi * u)


def block_text(text, font, px=4, side=8):
    """MC 式立体像素字：黑描边 + 深灰侧面 + 浅灰正面，再像素化。"""
    pad = side + 12
    tmp = Image.new("RGBA", (1600, 400), (0, 0, 0, 0))
    ImageDraw.Draw(tmp).text((pad, pad), text, font=font, fill=(255, 255, 255, 255))
    bbox = tmp.getbbox()
    tmp = tmp.crop(bbox)
    mask = tmp.split()[3]
    w, h = mask.size

    side_layer = Image.new("RGBA", (w + side, h + side), (0, 0, 0, 0))
    side_mask = mask.filter(ImageFilter.MaxFilter(3))
    side_layer.paste((58, 54, 52, 255), (side, side), side_mask)

    outline = mask.filter(ImageFilter.MaxFilter(5))
    outline_layer = Image.new("RGBA", (w + side, h + side), (0, 0, 0, 0))
    outline_layer.paste((20, 18, 18, 255), (0, 0), outline)

    front = Image.new("RGBA", (w + side, h + side), (0, 0, 0, 0))
    front.paste((238, 236, 232, 255), (0, 0), mask)

    out = Image.alpha_composite(outline_layer, side_layer)
    out = Image.alpha_composite(out, front)
    out = out.crop(out.getbbox())
    small = out.resize((max(1, out.width // px), max(1, out.height // px)), Image.BOX)
    return small.resize((small.width * px, small.height * px), Image.NEAREST)


def iso_cube(draw, cx, cy, s, gray=False):
    """在 (cx, cy) 画一个等距小立方体，cy 为立方体顶菱形中心。"""
    w = s / 2
    d = s / 4
    h = s * 0.92
    top = CUBE_TOP_G if gray else CUBE_TOP
    left = CUBE_LEFT_G if gray else CUBE_LEFT
    right = CUBE_RIGHT_G if gray else CUBE_RIGHT
    # 顶面菱形
    draw.polygon([(cx, cy - d), (cx + w, cy), (cx, cy + d), (cx - w, cy)], fill=top)
    # 左面
    draw.polygon([(cx - w, cy), (cx, cy + d), (cx, cy + d + h), (cx - w, cy + h)], fill=left)
    # 右面
    draw.polygon([(cx + w, cy), (cx, cy + d), (cx, cy + d + h), (cx + w, cy + h)], fill=right)


def build_cubes():
    """底座方块墙：底层 24 块紧密拼接、上层 18 块错位半格，托住标题群。"""
    cubes = []
    S = 38
    base_y = 664
    n0 = 24
    x0 = 960 - (n0 * S) / 2 + S / 2
    for i in range(n0):
        tx = x0 + i * S
        cubes.append(dict(tx=tx, ty=base_y, gray=(i % 4 == 3),
                          start=0.35 + i * 0.045, dur=0.60, layer=0))
    n1 = 18
    x1 = 960 - (n1 * S) / 2 + S / 2
    for i in range(n1):
        tx = x1 + i * S
        cubes.append(dict(tx=tx, ty=base_y - 34, gray=(i % 4 == 0),
                          start=0.72 + i * 0.045, dur=0.60, layer=1))
    return cubes


def main():
    os.makedirs(OUT, exist_ok=True)
    hero = Image.open(HERO).convert("RGB").resize((W, H))
    hero_arr = np.asarray(hero)

    f_big = ImageFont.truetype(FONT_EN, 104)
    f_mid = ImageFont.truetype(FONT_CN, 66)
    f_sml = ImageFont.truetype(FONT_CN, 32)
    f_tny = ImageFont.truetype(FONT_CN, 25)

    title = block_text("Bad Apple!!", f_big, px=4, side=8)
    sub1 = block_text("终端字符动画播放器", f_mid, px=3, side=5)
    t2 = Image.new("RGBA", (1500, 80), (0, 0, 0, 0))
    ImageDraw.Draw(t2).text((0, 0), "纯 C++17 手写 · 不依赖图像库 · Termux 免 Root",
                            font=f_sml, fill=(198, 212, 230, 255))
    sub2 = t2.crop(t2.getbbox())
    t3 = Image.new("RGBA", (1500, 70), (0, 0, 0, 0))
    ImageDraw.Draw(t3).text((0, 0), "忧渊 · Caesar1486/badapple-terminal-player",
                            font=f_tny, fill=(148, 166, 188, 255))
    sub3 = t3.crop(t3.getbbox())

    cubes = build_cubes()
    S = 38

    for fi in range(FRAMES):
        t = fi / FPS
        # 后层：背景 0.0–0.5s 从纯黑点亮
        bg_a = min(1.0, t / 0.5)
        arr = (hero_arr.astype(np.float32) * 0.28 * bg_a).astype(np.uint8)
        img = Image.fromarray(arr).convert("RGBA")

        # 中层：方块砸落
        layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        for c in cubes:
            p = (t - c["start"]) / c["dur"]
            if p <= 0:
                continue
            p = min(1.0, p)
            q = ease(p)
            cy = -120 + (c["ty"] + 120) * q
            # 落地轻微回弹
            if p > 0.82:
                u = (p - 0.82) / 0.18
                cy -= 6 * np.sin(np.pi * u)
            iso_cube(d, c["tx"], cy, S, gray=c["gray"])
        img = Image.alpha_composite(img, layer)

        # 标题区压暗条，保证前层文字可读
        band = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ImageDraw.Draw(band).rectangle([0, 120, W, 560], fill=(0, 0, 0, 80))
        img = Image.alpha_composite(img, band)

        # 前层：立体标题分层落位
        if t > 1.55:
            q = bounce((t - 1.55) / 0.45)
            y = -170 + 360 * q
            img.paste(title, (int((W - title.width) / 2), int(y)), title)
        if t > 2.05:
            img.paste(sub1, (int((W - sub1.width) / 2), 400), sub1)
        if t > 2.55:
            img.paste(sub2, (int((W - sub2.width) / 2), 500), sub2)
        if t > 3.05:
            img.paste(sub3, (int((W - sub3.width) / 2), 560), sub3)

        img.convert("RGB").save(f"{OUT}/f{fi:04d}.png")

    print("frames:", FRAMES)


if __name__ == "__main__":
    main()
