import glob, os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W, H = 1920, 1080
FPS = 30
CAT_N = 72          # 2.4s 真彩虹猫
HOOK_N = 76         # 2.53s 文字钩子
FLASH_N = 2
FONT_B = '/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc'

src = sorted(glob.glob('/tmp/nf2/f*.png'))
cat = [Image.open(p).convert('RGB') for p in src]
cat_full = [Image.open(f'build/cut/nyan4_frames/f{i:04d}.png').convert('RGB') for i in range(CAT_N)]

out = 'build/cut/hook_frames'
os.makedirs(out, exist_ok=True)
os.system(f'rm -f {out}/*.png')

f1 = ImageFont.truetype(FONT_B, 196, index=0)
f2 = ImageFont.truetype(FONT_B, 84, index=0)
f3 = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf', 46)

L1 = '这不是视频'
L2 = '2977 帧，全是字符'
L3 = 'BAD APPLE!! / terminal edition'

def ease_out(x):
    return 1 - (1 - x) ** 3

def draw_center(d, txt, font, cy, fill, alpha=255, dy=0, scale=1.0, shake=0):
    if scale != 1.0:
        pass
    bbox = d.textbbox((0, 0), txt, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    x = (W - tw) // 2 - bbox[0]
    y = cy - th // 2 - bbox[1] + dy + shake
    if alpha >= 255:
        d.text((x + 5, y + 7), txt, font=font, fill=(0, 0, 0))
        d.text((x, y), txt, font=font, fill=fill, stroke_width=4, stroke_fill=(0, 0, 0))
    else:
        d.text((x, y), txt, font=font, fill=fill + (alpha,), stroke_width=4,
               stroke_fill=(0, 0, 0, alpha))
    return x, y, tw, th

idx = 0
for i in range(CAT_N):
    cat_full[i].save(f'{out}/f{idx:04d}.png')
    idx += 1

for i in range(HOOK_N):
    t = i / FPS
    # 背景：彩虹猫继续飞，压暗 + 极缓推近
    base = Image.open(f'build/cut/nyan4_frames/f{(CAT_N + i) % 96:04d}.png').convert('RGB')
    z = 1.0 + 0.05 * (t / (HOOK_N / FPS))
    big = base.resize((int(W * z), int(H * z)), Image.BILINEAR)
    cx, cy = big.width // 2, big.height // 2
    base = big.crop((cx - W // 2, cy - H // 2, cx + W // 2, cy + H // 2))
    dark = np.asarray(base).astype(np.float32) * 0.30 + 8
    base = Image.fromarray(np.clip(dark, 0, 255).astype(np.uint8))
    base = base.filter(ImageFilter.GaussianBlur(1.2))

    im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    im.paste(base, (0, 0))
    d = ImageDraw.Draw(im)

    # 顶部署名小字
    if t > 0.25:
        a = int(255 * min(1, (t - 0.25) / 0.3))
        bb = d.textbbox((0, 0), L3, font=f3)
        d.text(((W - (bb[2] - bb[0])) // 2, 210), L3, font=f3,
               fill=(120, 200, 255, a))

    # 主标题：逐字弹出
    shake = 0
    if t > 0.95:
        shake = int(9 * math.exp(-(t - 0.95) * 12) * math.sin((t - 0.95) * 60))
    # 逐字定位
    bbox_all = d.textbbox((0, 0), L1, font=f1)
    total_w = bbox_all[2] - bbox_all[0]
    gap = 24
    x0 = (W - (total_w + gap * (len(L1) - 1))) // 2
    for k, ch in enumerate(L1):
        at = 0.30 + k * 0.09
        if t < at:
            continue
        p = min(1, (t - at) / 0.16)
        e = ease_out(p)
        sz = int(196 * (1.55 - 0.55 * e))
        fk = ImageFont.truetype(FONT_B, max(20, sz), index=0)
        ch_w = d.textbbox((0, 0), ch, font=fk)[2]
        px = x0 + k * (ch_w + gap * 2) + (196 - sz) // 2
        py = 470 - sz // 2 + shake
        a = int(255 * e)
        layer = Image.new('RGBA', (W, H), (0, 0, 0, 0))
        dl = ImageDraw.Draw(layer)
        dl.text((px + 6, py + 8), ch, font=fk, fill=(0, 0, 0, a))
        dl.text((px, py), ch, font=fk, fill=(255, 255, 255, a),
                stroke_width=5, stroke_fill=(0, 0, 0, a))
        im = Image.alpha_composite(im, layer)
        d = ImageDraw.Draw(im)

    # 副标题：上滑
    if t > 1.05:
        p = min(1, (t - 1.05) / 0.22)
        e = ease_out(p)
        dy = int(46 * (1 - e))
        a = int(255 * e)
        layer = Image.new('RGBA', (W, H), (0, 0, 0, 0))
        dl = ImageDraw.Draw(layer)
        bb = dl.textbbox((0, 0), L2, font=f2)
        tw = bb[2] - bb[0]
        dl.text(((W - tw) // 2 + 4, 640 + dy + 6), L2, font=f2, fill=(0, 0, 0, a))
        dl.text(((W - tw) // 2, 640 + dy), L2, font=f2, fill=(255, 213, 74, a),
                stroke_width=4, stroke_fill=(0, 0, 0, a))
        im = Image.alpha_composite(im, layer)
        d = ImageDraw.Draw(im)

    # 底部一条生长线
    if t > 0.6:
        p = min(1, (t - 0.6) / 0.5)
        lw = int(W * 0.62 * ease_out(p))
        d.rectangle([(W - lw) // 2, 780, (W + lw) // 2, 783], fill=(255, 255, 255, 180))

    im.convert('RGB').save(f'{out}/f{idx:04d}.png')
    idx += 1

for k in range(FLASH_N):
    Image.new('RGB', (W, H), (255, 255, 255)).save(f'{out}/f{idx:04d}.png')
    idx += 1

print('frames', idx)
