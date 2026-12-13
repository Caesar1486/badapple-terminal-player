#!/usr/bin/env python3
"""开场 v4：方块像素云 + 字符地形视差 + 方块体立体标题 + 一镜到底的推进收束。

借鉴的是公开 MC 片头的动作语言（像素云、方块体字标、长镜头、无硬切），
画面元素全部来自本工程自有素材与程序化几何：地形与近景剪影取自
assets/terminal-hero.png（自家播放器渲染出的真实字符帧），
云/光/粒子/立体字为代码绘制的图形层，不是文生图，也不含任何外部素材。

收尾不切黑：镜头加速推进、画面压暗符合终端黑底，直接接真实终端会话。
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W, H = 1920, 1080
FPS = 30
SECONDS = 6.9
FRAMES = int(FPS * SECONDS)
OUT = "build/cut/hook4_frames"
HERO = os.path.join(os.path.dirname(__file__), "..", "assets", "terminal-hero.png")

FONT_CN = "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"
FONT_EN = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"

rng = np.random.default_rng(4096)


def ease(t):
    t = max(0.0, min(1.0, t))
    return 1 - (1 - t) ** 3


def ease_io(t):
    """慢入慢出，镜头运动用它才不硬。"""
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def back(t, s=1.7):
    t = max(0.0, min(1.0, t))
    t -= 1
    return t * t * ((s + 1) * t + s) + 1


def plate(text, font, px=4, side=8, front=(238, 236, 232), side_col=(48, 46, 50),
          outline=(14, 13, 15)):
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
    """天顶深蓝到地平线青，MC 片头那种天色，但压暗配合终端主题。"""
    y = np.arange(H)[:, None] / H
    top = np.array([6, 16, 26], np.float32)
    mid = np.array([10, 44, 62], np.float32)
    bot = np.array([16, 78, 96], np.float32)
    a = np.clip(y / 0.55, 0, 1)
    b = np.clip((y - 0.55) / 0.45, 0, 1)
    col = top[None, None, :] * (1 - a[:, :, None]) + mid[None, None, :] * a[:, :, None]
    col = col * (1 - b[:, :, None]) + bot[None, None, :] * b[:, :, None]
    arr = np.repeat(col, W, axis=1).astype(np.uint8)
    return Image.fromarray(arr)


def cloud_sprite(seed, w=420, h=170, grid=14):
    """量化到网格的方块云：像素阶梯边缘，像一块块垒起来的云。"""
    g = np.random.default_rng(seed)
    gw, gh = w // grid, h // grid
    m = np.zeros((gh, gw), np.float32)
    for _ in range(g.integers(3, 5)):
        cx, cy = g.uniform(gw * 0.22, gw * 0.78), g.uniform(gh * 0.45, gh * 0.75)
        rx, ry = g.uniform(gw * 0.18, gw * 0.34), g.uniform(gh * 0.18, gh * 0.32)
        for yy in range(gh):
            for xx in range(gw):
                if ((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 <= 1.0:
                    m[yy, xx] = 1
    arr = np.kron(m, np.ones((grid, grid))) > 0.5
    ah, aw = arr.shape
    al = (arr * 255).astype(np.uint8)
    rgba = Image.new("RGBA", (aw, ah), (196, 232, 244, 255))
    # 顶亮下暗，像被天光打亮的一团
    yy = np.linspace(1.0, 0.55, ah).astype(np.float32)[:, None]
    rgba.putalpha(Image.fromarray((al.astype(np.float32) * yy).astype(np.uint8)))
    return rgba


def build_rays():
    lay = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(lay)
    ox, oy = W / 2, -430
    for i in range(13):
        a0 = -0.84 + i * 0.14
        a1 = a0 + 0.045
        r = 2300
        d.polygon([(ox, oy), (ox + r * np.sin(a0), oy + r * np.cos(a0)),
                   (ox + r * np.sin(a1), oy + r * np.cos(a1))], fill=60)
    lay = lay.filter(ImageFilter.GaussianBlur(22))
    core = Image.new("L", (W, H), 0)
    dc = ImageDraw.Draw(core)
    dc.polygon([(ox, oy), (ox + 2300 * np.sin(-0.16), oy + 2300 * np.cos(-0.16)),
                (ox + 2300 * np.sin(0.16), oy + 2300 * np.cos(0.16))], fill=54)
    core = core.filter(ImageFilter.GaussianBlur(46))
    lay = Image.fromarray(np.clip(np.asarray(lay, np.int16) + np.asarray(core, np.int16), 0, 255).astype(np.uint8))
    rgba = Image.new("RGBA", (W, H), (206, 240, 255, 255))
    rgba.putalpha(lay)
    return rgba


def build_glow():
    x = np.arange(W)[None, :]
    y = np.arange(H)[:, None]
    d = np.sqrt(((x - W / 2) / (W * 0.55)) ** 2 + ((y - 560) / (H * 0.6)) ** 2)
    g = np.clip(1 - d, 0, 1) ** 2 * 96
    rgba = Image.new("RGBA", (W, H), (32, 150, 172, 255))
    rgba.putalpha(Image.fromarray(g.astype(np.uint8)))
    return rgba


def build_particles(n=52):
    ps = []
    for _ in range(n):
        ps.append(dict(x=rng.uniform(0, W), y=rng.uniform(0, H), r=int(rng.integers(1, 3)),
                       spd=rng.uniform(22, 68), ph=rng.uniform(0, 6.28), amp=rng.uniform(4, 20)))
    return ps


def main():
    os.makedirs(OUT, exist_ok=True)
    hero = Image.open(HERO).convert("RGB").resize((W, H))
    hero_arr = np.asarray(hero).astype(np.float32)

    sky = build_sky()
    rays = build_rays()
    glow = build_glow()
    particles = build_particles()
    clouds = [(cloud_sprite(1000 + i, w=int(360 + 90 * (i % 3)), h=int(150 + 40 * (i % 2))),
               depth, sx, sy) for i, depth in enumerate([0.55, 0.55, 0.95, 0.95, 1.35, 1.35])
              for sx, sy in [(rng.uniform(-0.1, 1.1), rng.uniform(0.06, 0.42))]]

    f_hook = ImageFont.truetype(FONT_CN, 88)
    f_big = ImageFont.truetype(FONT_EN, 118)
    f_mid = ImageFont.truetype(FONT_CN, 62)
    f_acc = ImageFont.truetype(FONT_CN, 33)
    f_tny = ImageFont.truetype(FONT_CN, 25)

    hook1 = warp(plate("整部坏苹果", f_hook, px=4, side=16), angle=-1.4, shear=0.09)
    hook2 = warp(plate("是一行命令跑出来的", f_hook, px=4, side=16), angle=1.0, shear=-0.07)
    accent = plate("C++17 手写，没用一个图像库，Termux 不用 root", f_acc, px=2, side=6,
                   front=(206, 222, 236), side_col=(34, 40, 46))
    # 方块体字标：网格更大、侧面更厚，靠近 MC 那种像素块堆出来的招牌
    title = plate("BAD APPLE", f_big, px=7, side=26, front=(240, 236, 228),
                  side_col=(30, 52, 64), outline=(10, 14, 18))
    title = warp(title, angle=-0.8, shear=0.05)
    title_shadow = title.split()[3].point(lambda v: int(v * 0.55))
    sub = warp(plate("终端里的坏苹果", f_mid, px=3, side=12), angle=0.8, shear=-0.05)
    sign = plate("忧渊 · Caesar1486/badapple-terminal-player", f_tny, px=2, side=5,
                 front=(150, 172, 196), side_col=(30, 34, 40))

    Z0, Z1 = 5.55, 6.62  # 收束推进区间

    for fi in range(FRAMES):
        t = fi / FPS

        # ---- 背景：天色 ----
        img = sky.copy().convert("RGBA")

        # ---- 方块云三层视差 ----
        cl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        for spr, depth, sx, sy in clouds:
            x = (sx * W + t * 26 * depth) % (W + spr.width) - spr.width
            paste(cl, spr, x + spr.width / 2, sy * H, alpha=min(1.0, 0.30 + 0.22 * depth), s=depth)
        img = Image.alpha_composite(img, cl)

        # ---- 远景字符地形（慢推镜） ----
        push = 1.0 + 0.06 * ease_io(min(1.0, t / Z0))
        bh, bw = int(H / push), int(W / push)
        top = int((H - bh) / 2 + 24 * ease_io(min(1.0, t / Z0)))
        left = int((W - bw) / 2)
        bg = hero_arr[top:top + bh, left:left + bw]
        bg = np.asarray(Image.fromarray(bg.astype(np.uint8)).resize((W, H), Image.BICUBIC))
        fade = ease(t / 0.30)
        bg = (bg.astype(np.float32) * 0.60 * fade).astype(np.uint8)
        far = Image.fromarray(bg).convert("RGBA")
        far.putalpha(Image.new("L", (W, H), int(232 * fade)))
        img = Image.alpha_composite(img, far)

        # ---- 近景视差层 ----
        pn = 1.70 + 0.12 * ease_io(min(1.0, t / Z0))
        nh, nw = int(H / pn), int(W / pn)
        nx = int((W - nw) / 2 - 44 * ease_io(min(1.0, t / Z0)))
        near = hero_arr[H - nh:H, max(0, nx):max(0, nx) + nw]
        near = np.asarray(Image.fromarray(near.astype(np.uint8)).resize((W, H), Image.BICUBIC))
        near = (near.astype(np.float32) * 0.24).astype(np.uint8)
        nl = Image.fromarray(near).convert("RGBA")
        gy = np.arange(H, dtype=np.float32)[:, None]
        grad = np.clip((gy - 0.52 * H) / (0.26 * H), 0, 1)
        nl.putalpha(Image.fromarray((np.repeat(grad, W, axis=1) * 230 * fade).astype(np.uint8)))
        img = Image.alpha_composite(img, nl)

        # ---- 地平线青光 ----
        gl = glow.copy()
        if fade < 1:
            gl.putalpha(gl.split()[3].point(lambda v: int(v * fade)))
        img = Image.alpha_composite(img, gl)

        # ---- 光束 ----
        ra = rays.copy()
        if fade < 1:
            ra.putalpha(ra.split()[3].point(lambda v: int(v * fade)))
        img = Image.alpha_composite(img, ra)

        # ---- 粒子 ----
        pl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        pd = ImageDraw.Draw(pl)
        for p in particles:
            y = (p["y"] - t * p["spd"]) % (H + 40) - 20
            x = p["x"] + p["amp"] * np.sin(t * 1.15 + p["ph"])
            al = int(120 * (0.5 + 0.5 * np.sin(t * 2 + p["ph"])))
            pd.ellipse([x, y, x + p["r"] * 2, y + p["r"] * 2], fill=(202, 240, 255, max(18, al)))
        img = Image.alpha_composite(img, pl)

        # ---- 字牌动画 ----
        def anim(t_in, t_land, cx, cy, im, fade_out=None, shadow=False, lift=0.0):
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
                dy = 0.0
                al = 1.0
            yy = cy + dy - lift
            if fade_out is not None:
                u = max(0.0, min(1.0, (t - fade_out) / 0.45))
                al *= (1 - u ** 1.4)
                yy = cy - 112 * (u ** 0.9) - lift
                s *= (1 - 0.05 * u)
            if shadow and al > 0.05:
                sh = Image.new("RGBA", im.size, (0, 0, 0, 255))
                sh.putalpha(im.split()[3].point(lambda v: int(v * 0.5 * al)))
                sh = sh.resize((max(1, int(im.width * s)), max(1, int(im.height * s))), Image.BICUBIC)
                sh = sh.filter(ImageFilter.GaussianBlur(16))
                img.alpha_composite(sh, (int(cx - sh.width / 2 + 26), int(yy - sh.height / 2 + 34)))
            paste(img, im, cx, yy, al, s)

        anim(0.15, 0.82, W / 2, 352, hook1, fade_out=2.32)
        anim(0.92, 1.60, W / 2, 458, hook2, fade_out=2.42)

        if t > 1.70:
            al = min(1.0, (t - 1.70) / 0.32)
            yy = 552
            if t > 2.44:
                v = max(0.0, min(1.0, (t - 2.44) / 0.38))
                al *= (1 - v ** 1.3)
                yy -= 90 * (v ** 0.9)
            paste(img, accent, W / 2, yy, al, 1.0)

        anim(2.62, 3.34, W / 2, 320, title, shadow=True)
        anim(3.40, 3.96, W / 2, 452, sub)
        anim(4.02, 4.52, W / 2, 540, sign)

        # ---- 收束：镜头加速推进 + 压暗，交到终端黑底 ----
        z = 1.0
        if t > Z0:
            u = (t - Z0) / (Z1 - Z0)
            z = 1.0 + 1.5 * (u ** 2.1)
        if z > 1.01:
            cw, chh = W / z, H / z
            box = (int(W / 2 - cw / 2), int(H / 2 - chh / 2), int(W / 2 + cw / 2), int(H / 2 + chh / 2))
            img = img.crop(box).resize((W, H), Image.BICUBIC)
        if t > Z0:
            u = max(0.0, min(1.0, (t - Z0) / (Z1 - Z0)))
            dark = Image.new("RGBA", (W, H), (0, 0, 0, int(255 * (u ** 1.6))))
            img = Image.alpha_composite(img, dark)

        img.convert("RGB").save(f"{OUT}/f{fi:04d}.png")

    print("frames:", FRAMES)


if __name__ == "__main__":
    main()
