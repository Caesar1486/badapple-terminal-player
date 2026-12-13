# 片名卡 v2：纯设计稿（不自扮终端、不伪造输出）。字体直接渲染，无 AI 图、无假界面。
# 节奏：淡入上移 -> 副标题/数据依次浮现 -> 停留 -> 淡出。1920x1080 / 30fps。
import os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H = 1920, 1080
MONO = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"
CJKB = "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"
CJKR = "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc"

RED = (217, 80, 60)
WHITE = (238, 236, 240)
GRAY = (176, 180, 196)
META = (150, 154, 170)
FAINT = (130, 134, 152)


def clamp(x, lo=0.0, hi=1.0):
    return max(lo, min(hi, x))


def ease(x):
    x = clamp(x)
    return x * x * (3 - 2 * x)


def tint(rgb, a):
    return tuple(int(c * a) for c in rgb)


# 背景：上下微暖渐变 + 固定随机字符水印（种子固定，不随帧变）
rng = random.Random(20261213)
WASH = []
for _ in range(70):
    WASH.append((rng.randint(0, W), rng.randint(0, H),
                 rng.choice("#@%&*:;|/\\<>+=~"), rng.randint(10, 26)))


def base():
    g = np.zeros((H, W, 3), np.uint8)
    yy = np.arange(H)[:, None]
    v = 10 + 10 * (yy / H)
    g[..., 0] = v + 4
    g[..., 1] = v
    g[..., 2] = v + 2
    img = Image.fromarray(g)
    d = ImageDraw.Draw(img)
    for x, y, ch, fs in WASH:
        d.text((x, y), ch, font=ImageFont.truetype(MONO, fs),
               fill=(26, 24, 30))
    # 暗角
    vig = Image.new("L", (W, H), 0)
    vd = ImageDraw.Draw(vig)
    vd.ellipse((-W * 0.15, -H * 0.25, W * 1.15, H * 1.25), fill=255)
    vig = vig.filter(ImageFilter.GaussianBlur(120))
    dark = Image.new("RGB", (W, H), (0, 0, 0))
    img = Image.composite(img, dark, vig)
    return img


def draw_title(d, txt, f, x0, y0, gap, a, rise):
    """逐字符画：BAD 白、APPLE 红、!! 灰；带红色光晕。"""
    word_colors = {"BAD": WHITE, "APPLE": RED}
    # 光晕层
    glow = Image.new("RGB", (W, H), (0, 0, 0))
    gd = ImageDraw.Draw(glow)
    xx = x0
    for ch in txt:
        gd.text((xx, y0 + rise), ch, font=f, fill=tint(RED, 0.8))
        xx += f.getlength(ch) + gap
    glow = glow.filter(ImageFilter.GaussianBlur(28))
    img = Image.blend(base(), Image.blend(base(), glow, 0.5), a * 0.9)
    d = ImageDraw.Draw(img)
    xx = x0
    for ci, ch in enumerate(txt):
        if ch in "!":
            col = tint(FAINT, a)
        elif ci in range(4, 9):  # APPLE
            col = tint(RED, a)
        else:
            col = tint(WHITE, a)
        d.text((xx, y0 + rise), ch, font=f, fill=col)
        xx += f.getlength(ch) + gap
    return img


def frame(i, N):
    a = min(clamp(i / 10), clamp((N - 1 - i) / 10))
    rise = 36 * (1 - ease(clamp(i / 14)))
    sub_a = clamp((i - 16) / 12) * a
    meta_a = clamp((i - 26) / 12) * a
    au_a = clamp((i - 34) / 12) * a

    f_title = ImageFont.truetype(MONO, 138)
    txt = "BAD APPLE!!"
    gap = 22
    tw = sum(f_title.getlength(c) for c in txt) + gap * (len(txt) - 1)
    x0 = (W - tw) / 2
    y0 = 300
    img = draw_title(ImageDraw.Draw(base()), txt, f_title, x0, y0, gap, a, rise)
    d = ImageDraw.Draw(img)

    # 标题下红色短线，随副标题一起长出
    yl = y0 + 138 + 34
    lw = int(240 * ease(sub_a))
    d.line([(W / 2 - lw, yl), (W / 2 + lw, yl)], fill=tint(RED, sub_a), width=3)

    f_sub = ImageFont.truetype(CJKB, 56)
    sub = "终端字符动画播放器"
    d.text(((W - d.textlength(sub, font=f_sub)) / 2, yl + 34), sub,
           font=f_sub, fill=tint(GRAY, sub_a))

    f_meta = ImageFont.truetype(CJKR, 32)
    meta = "C++17 · 6572 帧 · 真彩色 · 30 fps"
    d.text(((W - d.textlength(meta, font=f_meta)) / 2, yl + 128), meta,
           font=f_meta, fill=tint(META, meta_a))

    f_au = ImageFont.truetype(CJKB, 38)
    au = "忧 渊"
    d.text(((W - d.textlength(au, font=f_au)) / 2, yl + 214), au,
           font=f_au, fill=tint(WHITE, au_a))

    f_repo = ImageFont.truetype(MONO, 30)
    repo = "github.com/Caesar1486/badapple-terminal-player"
    d.text(((W - d.textlength(repo, font=f_repo)) / 2, yl + 272), repo,
           font=f_repo, fill=tint(FAINT, au_a))
    return img


out = "build/cut/title2_frames"
os.makedirs(out, exist_ok=True)
N = 108  # 3.6 秒
for i in range(N):
    frame(i, N).save(f"{out}/t{i:04d}.png")
print("frames", N)
