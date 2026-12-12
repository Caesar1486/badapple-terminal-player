#!/usr/bin/env python3
"""引流钩子开场：终端字符地形 + 光束粒子视差推镜 + 立体像素字幕牌飞入落定。

学习的动作语言（来自公开的 MC 片头套路，仅借鉴手法，不复刻其工程与素材）：
  1) 像素阶梯地形剪影做远景，顶部放射光束，粒子缓慢上浮；
  2) 立体像素文字牌带轻微倾斜、从远处缩放飞入并落定回弹；
  3) 全程慢推镜（视差），前景字与背景不同速，制造纵深；
  4) 前后两组字用位移+透明度交替，衔接不切黑。

所有画面元素均由代码绘制：地形取自自有正片帧 assets/terminal-hero.png，
光束/粒子/立体字/描边均为程序化几何绘制，非 AI 文生图，不使用任何 MC 贴图或录屏。
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W, H = 1920, 1080
FPS = 30
SECONDS = 6.4
FRAMES = int(FPS * SECONDS)
OUT = "/tmp/build/hook_frames"
HERO = os.path.join(os.path.dirname(__file__), "..", "assets", "terminal-hero.png")

FONT_CN = "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"
FONT_EN = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"

rng = np.random.default_rng(20261212)


def ease(t):
    t = max(0.0, min(1.0, t))
    return 1 - (1 - t) ** 3


def back(t, s=1.7):
    """回弹缓动：先冲过头再落定。"""
    t = max(0.0, min(1.0, t))
    t -= 1
    return t * t * ((s + 1) * t + s) + 1


def plate(text, font, px=4, side=8, front=(238, 236, 232), side_col=(58, 54, 52),
          outline=(20, 18, 18)):
    """立体像素字牌：黑描边 + 深色侧面 + 浅色正面，再低分辨率放大。"""
    pad = side + 14
    tmp = Image.new("RGBA", (1800, 460), (0, 0, 0, 0))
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
    """轻微旋转 + 纵向错切，模拟字牌在空间里倾斜平放的透视感。"""
    if angle:
        im = im.rotate(angle, expand=True, resample=Image.BICUBIC)
    if shear:
        w, h = im.size
        pad = int(abs(shear) * h)
        canvas = Image.new("RGBA", (w + pad * 2, h), (0, 0, 0, 0))
        canvas.paste(im, (pad, 0))
        # 输出点 (x,y) 采样源点 (x - shear*y + shear*h/2, y)
        canvas = canvas.transform(
            canvas.size, Image.AFFINE,
            (1, -shear, shear * h / 2, 0, 1, 0), resample=Image.BICUBIC)
        im = canvas
    return im


def paste_plate(base, im, cx, cy, alpha=1.0, s=1.0):
    if alpha <= 0.01 or s <= 0.01:
        return
    if abs(s - 1.0) > 0.002:
        im = im.resize((max(1, int(im.width * s)), max(1, int(im.height * s))),
                       Image.LANCZOS)
    if alpha < 0.999:
        a = im.split()[3].point(lambda v: int(v * alpha))
        im = im.copy()
        im.putalpha(a)
    base.alpha_composite(im, (int(cx - im.width / 2), int(cy - im.height / 2)))


def build_rays():
    """顶部放射光束：半透明楔形拼成的光扇 + 中央亮锥，做柔化。"""
    lay = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(lay)
    ox, oy = W / 2, -420
    n = 13
    for i in range(n):
        a0 = -0.86 + i * 0.143
        a1 = a0 + 0.048
        r = 2300
        d.polygon([(ox, oy),
                   (ox + r * np.sin(a0), oy + r * np.cos(a0)),
                   (ox + r * np.sin(a1), oy + r * np.cos(a1))], fill=64)
    lay = lay.filter(ImageFilter.GaussianBlur(20))

    core = Image.new("L", (W, H), 0)
    dc = ImageDraw.Draw(core)
    dc.polygon([(ox, oy),
                (ox + 2300 * np.sin(-0.17), oy + 2300 * np.cos(-0.17)),
                (ox + 2300 * np.sin(0.17), oy + 2300 * np.cos(0.17))], fill=58)
    core = core.filter(ImageFilter.GaussianBlur(42))
    lay = Image.fromarray(np.clip(np.asarray(lay, np.int16) + np.asarray(core, np.int16), 0, 255).astype(np.uint8))

    rgba = Image.new("RGBA", (W, H), (255, 216, 198, 255))
    rgba.putalpha(lay)
    return rgba


def build_glow():
    """地平线暖光：给远景加一层纵深，避免整屏死黑。"""
    x = np.arange(W)[None, :]
    y = np.arange(H)[:, None]
    d = np.sqrt(((x - W / 2) / (W * 0.52)) ** 2 + ((y - 520) / (H * 0.62)) ** 2)
    g = np.clip(1 - d, 0, 1) ** 2 * 118
    lay = Image.fromarray(g.astype(np.uint8))
    rgba = Image.new("RGBA", (W, H), (150, 58, 46, 255))
    rgba.putalpha(lay)
    return rgba


def build_particles(n=46):
    ps = []
    for _ in range(n):
        ps.append(dict(x=rng.uniform(0, W), y=rng.uniform(0, H),
                       r=rng.integers(1, 3), spd=rng.uniform(26, 74),
                       ph=rng.uniform(0, 6.28), amp=rng.uniform(4, 18)))
    return ps


def main():
    os.makedirs(OUT, exist_ok=True)
    hero = Image.open(HERO).convert("RGB").resize((W, H))
    hero_arr = np.asarray(hero).astype(np.float32)

    f_hook = ImageFont.truetype(FONT_CN, 92)
    f_big = ImageFont.truetype(FONT_EN, 104)
    f_mid = ImageFont.truetype(FONT_CN, 66)
    f_acc = ImageFont.truetype(FONT_CN, 34)
    f_tny = ImageFont.truetype(FONT_CN, 26)

    hook1 = warp(plate("居然只用一行命令", f_hook, px=4, side=16), angle=-1.4, shear=0.09)
    hook2 = warp(plate("就在终端跑完坏苹果", f_hook, px=4, side=16), angle=1.0, shear=-0.07)
    accent = plate("纯 C++17 手写 · 不用任何图像库 · Termux 免 Root", f_acc, px=2, side=6,
                   front=(206, 218, 234), side_col=(40, 44, 50))
    title = warp(plate("Bad Apple!!", f_big, px=4, side=15), angle=-1.0, shear=0.06)
    sub = warp(plate("终端字符动画播放器", f_mid, px=3, side=11), angle=0.8, shear=-0.05)
    sign = plate("忧渊 · Caesar1486/badapple-terminal-player", f_tny, px=2, side=5,
                 front=(150, 168, 190), side_col=(34, 36, 40))

    rays = build_rays()
    glow = build_glow()
    particles = build_particles()

    for fi in range(FRAMES):
        t = fi / FPS

        # ---- 背景：地形 + 慢推镜 ----
        push = 1.0 + 0.055 * min(1.0, t / SECONDS)
        bh, bw = int(H / push), int(W / push)
        top = int((H - bh) / 2 + 26 * min(1.0, t / SECONDS))
        left = int((W - bw) / 2)
        bg = hero_arr[top:top + bh, left:left + bw]
        bg = np.asarray(Image.fromarray(bg.astype(np.uint8)).resize((W, H), Image.BICUBIC))
        fade = min(1.0, t / 0.45)
        bg = (bg.astype(np.float32) * 0.47 * fade).astype(np.uint8)

        img = Image.fromarray(bg).convert("RGBA")

        # ---- 近景视差层：同一剪影放大、贴底、反向缓慢横移，做出三层纵深 ----
        pn = 1.72 + 0.10 * min(1.0, t / SECONDS)
        nh, nw = int(H / pn), int(W / pn)
        ntop = H - nh
        nx = int((W - nw) / 2 - 46 * min(1.0, t / SECONDS))
        near = hero_arr[ntop:ntop + nh, max(0, nx):max(0, nx) + nw]
        near = np.asarray(Image.fromarray(near.astype(np.uint8)).resize((W, H), Image.BICUBIC))
        near = (near.astype(np.float32) * 0.20).astype(np.uint8)
        nl = Image.fromarray(near).convert("RGBA")
        gy = np.arange(H, dtype=np.float32)[:, None]
        grad = np.clip((gy - 0.52 * H) / (0.26 * H), 0, 1)
        amask = (np.repeat(grad, W, axis=1) * 235 * fade).astype(np.uint8)
        nl.putalpha(Image.fromarray(amask))
        img = Image.alpha_composite(img, nl)

        # 地平线暖光（纵深）
        gl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        gl.paste(glow, (0, 0), glow)
        if fade < 1:
            gl.putalpha(gl.split()[3].point(lambda v: int(v * fade)))
        img = Image.alpha_composite(img, gl)

        # 顶部压暗，给字牌留出可读区域
        shade = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ImageDraw.Draw(shade).rectangle([0, 0, W, 640], fill=(0, 0, 0, 96))
        img = Image.alpha_composite(img, shade)

        # ---- 光束（随推镜缓慢增强） ----
        ra = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ra.paste(rays, (0, 0), rays)
        if fade < 1:
            a = ra.split()[3].point(lambda v: int(v * fade))
            ra.putalpha(a)
        img = Image.alpha_composite(img, ra)

        # ---- 粒子漂移 ----
        pl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        pd = ImageDraw.Draw(pl)
        for p in particles:
            y = (p["y"] - t * p["spd"]) % (H + 40) - 20
            x = p["x"] + p["amp"] * np.sin(t * 1.2 + p["ph"])
            al = int(110 * (0.5 + 0.5 * np.sin(t * 2 + p["ph"]))) 
            pd.ellipse([x, y, x + p["r"] * 2, y + p["r"] * 2],
                       fill=(255, 226, 206, max(20, al)))
        img = Image.alpha_composite(img, pl)

        # ---- 钩子字牌：飞入落定 ----
        def anim(t_in, t_land, cx, cy, im, lift=0.0, fade_out=None):
            if t < t_in:
                return
            p = (t - t_in) / max(1e-3, t_land - t_in)
            if p < 1.0:
                q = back(min(1.0, p), 1.5)
                s = 0.62 + 0.40 * q
                dy = 44 * (1 - ease(p))
                al = min(1.0, p * 3.4)
            else:
                s = 1.0 + 0.01 * np.sin((t - t_land) * 3.0)
                dy = 0.0
                al = 1.0
            yy = cy + dy - lift
            if fade_out is not None:
                u = max(0.0, min(1.0, (t - fade_out) / 0.55))
                al *= (1 - u ** 1.4)
                yy = cy - 118 * (u ** 0.9) - lift
                s *= (1 - 0.06 * u)
            paste_plate(img, im, cx, yy, al, s)

        anim(0.45, 1.22, W / 2, 366, hook1, fade_out=2.60)
        anim(1.30, 2.02, W / 2, 472, hook2, fade_out=2.68)

        # 小字定位线
        if t > 2.12:
            u = 1.0
            al = min(1.0, (t - 2.12) / 0.42)
            yy = 566
            if t > 2.74:
                v = max(0.0, min(1.0, (t - 2.74) / 0.52))
                al *= (1 - v ** 1.3)
                yy -= 96 * (v ** 0.9)
            paste_plate(img, accent, W / 2, yy, al, 1.0)

        # ---- 主标题接续（与钩子出画重叠，不切黑） ----
        anim(3.32, 4.06, W / 2, 300, title)
        anim(4.10, 4.68, W / 2, 428, sub)
        anim(4.72, 5.18, W / 2, 528, sign)

        img.convert("RGB").save(f"{OUT}/f{fi:04d}.png")

    print("frames:", FRAMES)


if __name__ == "__main__":
    main()
