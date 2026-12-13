# B 站封面：两张都由成片真实帧 / 已渲片名卡出图，无 AI 生成图。
# A = 真实字符画帧强化对比；B = 片名卡干净背景。1920x1080。
import os
from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H = 1920, 1080
MONO = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"
CJKB = "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"
CJKR = "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc"
RED = (217, 80, 60)
WHITE = (238, 236, 240)
GRAY = (176, 180, 196)
FAINT = (130, 134, 152)

CUT = "build/cut"
SRC = "/home/user/Doubao/chats/38459872431569922/badapple-full-30fps.mp4"


def enhance_frame(path):
    im = Image.open(path).convert("RGB")
    r, g, b = im.split()
    # 红色字帧：抬高红通道对比，压掉绿/蓝，保留黑底
    r = r.point(lambda v: int(min(255, v * 1.55)))
    g = g.point(lambda v: int(v * 0.35))
    b = b.point(lambda v: int(v * 0.35))
    im = Image.merge("RGB", (r, g, b))
    return im


def text_block(d, x, y, title_size, sub, meta):
    f_t = ImageFont.truetype(MONO, title_size)
    words = [("BAD", WHITE), ("APPLE", RED), ("!!", FAINT)]
    gap = 20
    tw = sum(f_t.getlength(w) for w, _ in words) + gap * (len(words) - 1)
    xx = x
    for w, col in words:
        d.text((xx, y), w, font=f_t, fill=col)
        xx += f_t.getlength(w) + gap
    f_s = ImageFont.truetype(CJKB, 50)
    d.text((x, y + title_size + 34), sub, font=f_s, fill=GRAY)
    f_m = ImageFont.truetype(CJKR, 30)
    d.text((x, y + title_size + 118), meta, font=f_m, fill=FAINT)


# 封面 A：真实帧强化
A = enhance_frame(f"{CUT}/cover_frames/full_100.png")
# 左侧压暗，给文字留位置
dark = Image.new("RGB", (W, H), (0, 0, 0))
mask = Image.new("L", (W, H), 0)
md = ImageDraw.Draw(mask)
for x in range(W // 2):
    md.line([(x, 0), (x, H)], fill=int(150 * (1 - x / (W / 2))))
A = Image.composite(A, dark, mask)
A = Image.blend(A, Image.new("RGB", (W, H), (8, 6, 8)), 0.25)
d = ImageDraw.Draw(A)
text_block(d, 150, 380, 132, "终端字符动画播放器", "C++17 · 6572 帧 · 真彩色 30fps · 忧渊")
A.save(f"{CUT}/cover_A.png")

# 封面 B：直接用片名卡那帧（已居中、已配字）
B = Image.open(f"{CUT}/title2_frames/t0070.png").convert("RGB")
B.save(f"{CUT}/cover_B.png")
print("covers saved")
