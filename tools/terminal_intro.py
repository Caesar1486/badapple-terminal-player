#!/usr/bin/env python3
"""终端题材开场 v2：剪影有序扫入成型 + MC 式立体像素标题落位。
目标画面取自自有正片帧 assets/terminal-hero.png，无 AI 生成画面。"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W, H = 1920, 1080
FPS = 30
SECONDS = 4.6
FRAMES = int(FPS * SECONDS)
OUT = "/tmp/build/term_frames"
HERO = os.path.join(os.path.dirname(__file__), "..", "assets", "terminal-hero.png")

FONT_CN = "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"
FONT_EN = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"


def ease(t):
    t = max(0.0, min(1.0, t))
    return 1 - (1 - t) ** 3


def bounce(t):
    t = max(0.0, min(1.0, t))
    if t < 0.72:
        return ease(t / 0.72)
    u = (t - 0.72) / 0.28
    return 1 - 0.05 * np.sin(np.pi * u)


def block_text(text, font, px=4, side=7):
    """MC 式立体像素字：黑描边 + 深灰侧面 + 浅灰正面，再像素化。"""
    pad = side + 12
    tmp = Image.new("RGBA", (1600, 400), (0, 0, 0, 0))
    d = ImageDraw.Draw(tmp)
    d.text((pad, pad), text, font=font, fill=(255, 255, 255, 255))
    bbox = tmp.getbbox()
    tmp = tmp.crop(bbox)

    mask = tmp.split()[3]
    w, h = mask.size

    # 侧面（深灰，向下右偏移）
    side_layer = Image.new("RGBA", (w + side, h + side), (0, 0, 0, 0))
    side_mask = mask.filter(ImageFilter.MaxFilter(3))
    side_layer.paste((58, 54, 52, 255), (side, side), side_mask)

    # 描边：黑圈
    outline = mask.filter(ImageFilter.MaxFilter(5))
    outline_layer = Image.new("RGBA", (w + side, h + side), (0, 0, 0, 0))
    outline_layer.paste((20, 18, 18, 255), (0, 0), outline)

    # 正面
    front = Image.new("RGBA", (w + side, h + side), (0, 0, 0, 0))
    front.paste((238, 236, 232, 255), (0, 0), mask)

    out = Image.alpha_composite(outline_layer, side_layer)
    out = Image.alpha_composite(out, front)
    bbox2 = out.getbbox()
    out = out.crop(bbox2)

    small = out.resize((max(1, out.width // px), max(1, out.height // px)), Image.BOX)
    return small.resize((small.width * px, small.height * px), Image.NEAREST)


def plain_text(text, font, px=4):
    tmp = Image.new("RGBA", (1500, 120), (0, 0, 0, 0))
    ImageDraw.Draw(tmp).text((10, 10), text, font=font, fill=(255, 255, 255, 255))
    bbox = tmp.getbbox()
    tmp = tmp.crop(bbox)
    small = tmp.resize((max(1, tmp.width // px), max(1, tmp.height // px)), Image.BOX)
    return small.resize((small.width * px, small.height * px), Image.NEAREST)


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

    rows = 68
    row_h = H / rows

    for fi in range(FRAMES):
        t = fi / FPS
        # 有序从上往下扫入，1.7s 内成型
        progress = min(1.0, t / 1.7)
        lit_rows = int(progress * rows)

        arr = hero_arr.copy()
        for r in range(rows):
            y0 = int(r * row_h)
            y1 = int((r + 1) * row_h)
            if r >= lit_rows:
                band = arr[y0:y1].astype(np.float32) * 0.22
                arr[y0:y1] = band.astype(np.uint8)

        img = Image.fromarray(arr).convert("RGBA")

        # 标题区压暗条，保证立体字可读
        band_ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ImageDraw.Draw(band_ov).rectangle([0, 120, W, 470], fill=(0, 0, 0, 90))
        img = Image.alpha_composite(img, band_ov)

        if t > 1.55:
            q = bounce((t - 1.55) / 0.45)
            y = -170 + 290 * q
            img.paste(title, (int((W - title.width) / 2), int(y)), title)
        if t > 2.35:
            img.paste(sub1, (int((W - sub1.width) / 2), 500), sub1)
        if t > 3.00:
            img.paste(sub2, (int((W - sub2.width) / 2), 620), sub2)
        if t > 3.55:
            img.paste(sub3, (int((W - sub3.width) / 2), 690), sub3)

        img.convert("RGB").save(f"{OUT}/f{fi:04d}.png")

    print("frames:", FRAMES)


if __name__ == "__main__":
    main()
