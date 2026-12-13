#!/usr/bin/env python3
"""开场 v5：一块一块的天、方块地形、方块体字标，一镜到底推进后交棒给真实终端。

画面来源：
  - 地形剪影由 assets/terrain-blocky.png 提供，该图是从本人正片
    (badapple-30fps.mp4) 第 24 秒的真实帧里取 80×30 格能量做高度量化生成，
    是自家播放器画面，不是文生图、不借用任何外部素材；
  - 云、光、粒子、字标为纯代码绘制的图形层。
收尾不硬切：镜头加速前推、压暗到终端黑底，接真实 pty 会话录像。
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W, H = 1920, 1080
FPS = 30
SECONDS = 6.9
FRAMES = int(FPS * SECONDS)
OUT = "build/cut/hook5_frames"
TERR = os.path.join(os.path.dirname(__file__), "..", "assets", "terrain-blocky.png")

FONT_CN = "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"
FONT_EN = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"

rng = np.random.default_rng(4096)


def ease(t):
    return 1 - (1 - max(0.0, min(1.0, t))) ** 3


def ease_io(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def back(t, s=1.7):
    t = max(0.0, min(1.0, t)) - 1
    return t * t * ((s + 1) * t + s) + 1


def plate(text, font, px=4, side=8, front=(238, 236, 232), side_col=(48, 46, 50), outline=(14, 13, 15)):
    pad = side + 14
    tmp = Image.new("RGBA", (2000, 520), (0, 0, 0, 0))
    ImageDraw.Draw(tmp).text((pad, pad), text, font=font, fill=(255, 255, 255, 255))
    bbox = tmp.getbbox()
    if not bbox:
        return Image.new("RGBA", (1, 1), (0, 0, 0, 0))
    tmp = tmp.crop(bbox)
    mask = tmp.split()[3]
    w, h = mask.size
    side_layer = Image.new("RGBA", (w + side, h + side), (0, 0, 0, 0))
    side_layer.paste(side_col + (255,), (side, side), mask.filter(ImageFilter.MaxFilter(3)))
    out_layer = Image.new("RGBA", (w + side, h + side), (0, 0, 0, 0))
    out_layer.paste(outline + (255,), (0, 0), mask.filter(ImageFilter.MaxFilter(5)))
    front_layer = Image.new("RGBA", (w + side, h + side), (0, 0, 0, 0))
    front_layer.paste(front + (255,), (0, 0), mask)
    im = Image.alpha_composite(out_layer, side_layer)
    im = Image.alpha_composite(im, front_layer)
    im = im.crop(im.getbbox())
    small = im.resize((max(1, im.width // px), max(1, im.height // px)), Image.BOX)
    return small.resize((small.width * px, small.height * px), Image.NEAREST)


def warp(im, angle=0.0, shear=0.0):
    if angle:
        im = im.rotate(angle, expand=True, resample=Image.BICUBIC)
    if shear:
        w, h = im.size
        pad = int(abs(shear) * h)
        canvas = Image.new("RGBA", (w + pad * 2, h), (0, 0, 0, 0))
        canvas.paste(im, (pad, 0))
        canvas = canvas.transform(canvas.size, Image.AFFINE,
                                  (1, -shear, shear * h / 2, 0, 1, 0), resample=Image.BICUBIC)
        im = canvas
    return im


def paste(base, im, cx, cy, alpha=1.0, s=1.0):
    if alpha <= 0.02 or s <= 0.02:
        return
    if abs(s - 1.0) > 0.002:
        im = im.resize((max(1, int(im.width * s)), max(1, int(im.height * s))), Image.BICUBIC)
    if alpha < 0.995:
        a = im.split()[3].point(lambda v: int(v * alpha))
        im = im.copy()
        im.putalpha(a)
    base.alpha_composite(im, (int(cx - im.width / 2), int(cy - im.height / 2)))


def build_sky():
    y = np.arange(H)[:, None] / H
    top = np.array([7, 17, 28], np.float32)
    mid = np.array([11, 48, 66], np.float32)
    bot = np.array([20, 86, 102], np.float32)
    a = np.clip(y / 0.58, 0, 1)
    b = np.clip((y - 0.58) / 0.42, 0, 1)
    col = top[None, None, :] * (1 - a[:, :, None]) + mid[None, None, :] * a[:, :, None]
    col = col * (1 - b[:, :, None]) + bot[None, None, :] * b[:, :, None]
    return Image.fromarray(np.repeat(col, W, axis=1).astype(np.uint8))


def cloud_sprite(seed, w=460, h=180, grid=16):
    g = np.random.default_rng(seed)
    gw, gh = w // grid, h // grid
    m = np.zeros((gh, gw), np.float32)
    for _ in range(int(g.integers(3, 5))):
        cx, cy = g.uniform(gw * 0.22, gw * 0.78), g.uniform(gh * 0.40, gh * 0.72)
        rx, ry = g.uniform(gw * 0.20, gw * 0.36), g.uniform(gh * 0.20, gh * 0.34)
        yy, xx = np.mgrid[0:gh, 0:gw]
        m = np.maximum(m, (((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 <= 1.0).astype(np.float32))
    arr = np.kron(m, np.ones((grid, grid))) > 0.5
    ah, aw = arr.shape
    al = (arr * 255).astype(np.uint8)
    rgba = Image.new("RGBA", (aw, ah), (198, 236, 248, 255))
    yy = np.linspace(1.0, 0.5, ah).astype(np.float32)[:, None]
    rgba.putalpha(Image.fromarray((al.astype(np.float32) * yy).astype(np.uint8)))
    return rgba


def build_light():
    """顶部中央的柔光锥，只用一次大范围模糊，避免出现条带。"""
    lay = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(lay)
    d.polygon([(W / 2, -320), (W / 2 - 760, H), (W / 2 + 760, H)], fill=70)
    lay = lay.filter(ImageFilter.GaussianBlur(70))
    core = Image.new("L", (W, H), 0)
    dc = ImageDraw.Draw(core)
    dc.polygon([(W / 2, -260), (W / 2 - 300, H), (W / 2 + 300, H)], fill=72)
    core = core.filter(ImageFilter.GaussianBlur(96))
    lay = Image.fromarray(np.clip(np.asarray(lay, np.int16) + np.asarray(core, np.int16), 0, 255).astype(np.uint8))
    rgba = Image.new("RGBA", (W, H), (198, 236, 255, 255))
    rgba.putalpha(lay)
    return rgba


def build_particles(n=54):
    ps = []
    for _ in range(n):
        ps.append(dict(x=rng.uniform(0, W), y=rng.uniform(0, H), r=int(rng.integers(1, 4)),
                       spd=rng.uniform(20, 70), ph=rng.uniform(0, 6.28), amp=rng.uniform(4, 22)))
    return ps


def terrain_layer(mask_img, scale, dy, bright, tint_top=(120, 226, 236), tint_bot=(8, 26, 36)):
    """把方块剪影做成带颜色渐变的地形；mask 用 NEAREST 放大保持方块边缘。"""
    h = int(mask_img.height * scale)
    w = int(mask_img.width * scale)
    m = mask_img.resize((w, h), Image.NEAREST)
    yy = np.linspace(0, 1, h)[:, None]
    top = np.array(tint_top, np.float32)
    bot = np.array(tint_bot, np.float32)
    col = top[None, None, :] * (1 - yy[:, :, None]) + bot[None, None, :] * yy[:, :, None]
    arr = np.repeat(col, w, axis=1) * bright
    rgb = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
    rgba = rgb.convert("RGBA")
    rgba.putalpha(m)
    return rgba


def main():
    os.makedirs(OUT, exist_ok=True)
    mask = Image.open(TERR).convert("L")
    sky = build_sky()
    light = build_light()
    particles = build_particles()

    cloud_specs = []
    for i, depth in enumerate([0.62, 0.62, 1.0, 1.0, 1.45, 1.45, 1.45]):
        spr = cloud_sprite(2000 + i, w=int(420 + 120 * (i % 3)), h=int(170 + 50 * (i % 2)))
        cloud_specs.append((spr, depth, rng.uniform(-0.1, 1.1), rng.uniform(0.05, 0.40)))

    f_hook = ImageFont.truetype(FONT_CN, 88)
    f_big = ImageFont.truetype(FONT_EN, 118)
    f_mid = ImageFont.truetype(FONT_CN, 62)
    f_acc = ImageFont.truetype(FONT_CN, 33)
    f_tny = ImageFont.truetype(FONT_CN, 25)

    hook1 = warp(plate("整部坏苹果", f_hook, px=4, side=16), angle=-1.4, shear=0.09)
    hook2 = warp(plate("是一行命令跑出来的", f_hook, px=4, side=16), angle=1.0, shear=-0.07)
    accent = plate("C++17 手写，没用一个图像库，Termux 不用 root", f_acc, px=2, side=6,
                   front=(208, 224, 238), side_col=(30, 38, 44))
    title = warp(plate("BAD APPLE", f_big, px=7, side=26, front=(242, 238, 230),
                       side_col=(26, 50, 62), outline=(9, 13, 17)), angle=-0.7, shear=0.045)
    sub = warp(plate("终端里的坏苹果", f_mid, px=3, side=12), angle=0.7, shear=-0.045)
    sign = plate("忧渊 · Caesar1486/badapple-terminal-player", f_tny, px=2, side=5,
                 front=(152, 174, 198), side_col=(28, 32, 38))

    Z0, Z1 = 5.60, 6.75

    for fi in range(FRAMES):
        t = fi / FPS
        fade = ease(t / 0.32)

        img = sky.copy().convert("RGBA")

        # 云：三层不同速度、不同亮度
        cl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        for spr, depth, sx, sy in cloud_specs:
            x = (sx * W + t * 22 * depth) % (W + spr.width) - spr.width
            paste(cl, spr, x + spr.width / 2, sy * H, alpha=(0.34 + 0.20 * depth) * fade, s=depth)
        img = Image.alpha_composite(img, cl)

        # 远景地形（慢推）
        push = 1.0 + 0.055 * ease_io(min(1.0, t / Z0))
        far = terrain_layer(mask, 1.06 * push, 0, 0.78)
        fh = far.height
        img.alpha_composite(far, (int((W - far.width) / 2),
                                  int(H - fh + 26 - 16 * ease_io(min(1.0, t / Z0)))))

        # 近景地形（更快、更暗）
        pn = 1.55 + 0.14 * ease_io(min(1.0, t / Z0))
        near = terrain_layer(mask, pn, 0, 0.34, tint_top=(60, 150, 170), tint_bot=(4, 14, 22))
        nh = near.height
        img.alpha_composite(near, (int((W - near.width) / 2 - 44 * ease_io(min(1.0, t / Z0))),
                                   int(H - nh + 70)))

        # 光锥（在地形之上、字之下，压暗一点免得糊）
        la = light.copy()
        if fade < 1:
            la.putalpha(la.split()[3].point(lambda v: int(v * fade)))
        img = Image.alpha_composite(img, la)

        # 粒子
        pl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        pd = ImageDraw.Draw(pl)
        for p in particles:
            y = (p["y"] - t * p["spd"]) % (H + 40) - 20
            x = p["x"] + p["amp"] * np.sin(t * 1.15 + p["ph"])
            al = int(120 * (0.5 + 0.5 * np.sin(t * 2 + p["ph"])))
            pd.ellipse([x, y, x + p["r"] * 2, y + p["r"] * 2], fill=(206, 242, 255, max(18, al)))
        img = Image.alpha_composite(img, pl)

        def anim(t_in, t_land, cx, cy, im, fade_out=None, shadow=False):
            if t < t_in:
                return
            p = (t - t_in) / max(1e-3, t_land - t_in)
            if p < 1.0:
                q = back(min(1.0, p), 1.5)
                s = 0.66 + 0.36 * q
                dy = 40 * (1 - ease(p))
                al = min(1.0, p * 3.2)
            else:
                s = 1.0 + 0.008 * np.sin((t - t_land) * 3.0)
                dy, al = 0.0, 1.0
            yy = cy + dy
            if fade_out is not None:
                u = max(0.0, min(1.0, (t - fade_out) / 0.45))
                al *= (1 - u ** 1.4)
                yy = cy - 110 * (u ** 0.9)
                s *= (1 - 0.05 * u)
            if shadow and al > 0.05:
                sh = Image.new("RGBA", im.size, (0, 0, 0, 255))
                sh.putalpha(im.split()[3].point(lambda v: int(v * 0.5 * al)))
                sh = sh.resize((max(1, int(im.width * s)), max(1, int(im.height * s))), Image.BICUBIC)
                sh = sh.filter(ImageFilter.GaussianBlur(18))
                img.alpha_composite(sh, (int(cx - sh.width / 2 + 22), int(yy - sh.height / 2 + 30)))
            paste(img, im, cx, yy, al, s)

        anim(0.15, 0.82, W / 2, 344, hook1, fade_out=2.30)
        anim(0.92, 1.58, W / 2, 450, hook2, fade_out=2.40)

        if t > 1.68:
            al = min(1.0, (t - 1.68) / 0.32)
            yy = 544
            if t > 2.42:
                v = max(0.0, min(1.0, (t - 2.42) / 0.38))
                al *= (1 - v ** 1.3)
                yy -= 88 * (v ** 0.9)
            paste(img, accent, W / 2, yy, al, 1.0)

        anim(2.58, 3.30, W / 2, 306, title, shadow=True)
        anim(3.36, 3.92, W / 2, 438, sub)
        anim(3.98, 4.48, W / 2, 528, sign)

        z = 1.0
        if t > Z0:
            u = (t - Z0) / (Z1 - Z0)
            z = 1.0 + 1.6 * (u ** 2.1)
        if z > 1.01:
            cw, chh = W / z, H / z
            img = img.crop((int(W / 2 - cw / 2), int(H / 2 - chh / 2),
                            int(W / 2 + cw / 2), int(H / 2 + chh / 2))).resize((W, H), Image.BICUBIC)
        if t > Z0:
            u = max(0.0, min(1.0, (t - Z0) / (Z1 - Z0)))
            img = Image.alpha_composite(img, Image.new("RGBA", (W, H), (0, 0, 0, int(255 * (u ** 1.5)))))

        img.convert("RGB").save(f"{OUT}/f{fi:04d}.png")

    print("frames:", FRAMES)


if __name__ == "__main__":
    main()
