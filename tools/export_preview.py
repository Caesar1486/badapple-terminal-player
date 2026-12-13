#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""把 frames.bin 中指定帧渲染成彩色字符画 PNG 预览（与播放器同一套调色板/字符梯度）。"""
import argparse
import os
import struct

from PIL import Image, ImageDraw, ImageFont
import numpy as np

W, H = 80, 30
SHADE = ["#", "*", ".", " "]
# 候选等宽字体路径；都找不到时回退 Pillow 内置默认字体
FONT_CANDIDATES = [
    "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf",
    "/usr/share/fonts/dejavu/DejaVuSansMono.ttf",
    "/usr/share/fonts/noto/NotoSansMono-Regular.ttf",
]


def load_font(size: int) -> ImageFont.FreeTypeFont:
    for path in FONT_CANDIDATES:
        if os.path.exists(path):
            return ImageFont.truetype(path, size)
    return ImageFont.load_default()


def build_lut() -> np.ndarray:
    anchors = [
        (0.00,  59,  10,  10),
        (0.18, 122,  31,  31),
        (0.38, 181,  70,  46),
        (0.58, 217, 130,  74),
        (0.75, 232, 176, 106),
        (0.88, 242, 217, 168),
        (1.00, 251, 243, 226),
    ]
    xs = np.array([a[0] for a in anchors])
    idx = np.linspace(0, 1, 256)
    chans = [np.interp(idx, xs, [a[c] for a in anchors]) for c in (1, 2, 3)]
    return np.stack(chans, axis=1).astype(np.uint8)


def load_frames(path: str):
    with open(path, "rb") as f:
        data = f.read()
    magic = data[:4]
    if magic != b"BADP":
        raise SystemExit("帧数据魔数不符")
    ver, w, h, n = struct.unpack("<HHHI", data[4:14])
    bpf = w * h
    if ver != 2:
        raise SystemExit(f"不支持的数据版本: {ver}")
    stream = np.frombuffer(data[14:14 + bpf * n], dtype=np.uint8)
    return stream.reshape(n, h, w), w, h


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--data", default="data/frames.bin")
    ap.add_argument("--frame", type=int, default=150)
    ap.add_argument("--out", required=True)
    args = ap.parse_args()

    frames, w, h = load_frames(args.data)
    if not (1 <= args.frame <= len(frames)):
        raise SystemExit(f"帧号超出范围 1..{len(frames)}")
    idx = frames[args.frame - 1]
    pal = build_lut()

    fs = 24
    font = load_font(fs)
    cw, ch = fs * 0.6, fs * 1.05
    pad = 30
    img = Image.new("RGB", (int(w * cw + pad * 2), int(h * ch + pad * 2)), "white")
    d = ImageDraw.Draw(img)

    for y in range(h):
        for x in range(w):
            ci = int(idx[y, x])
            r, g, b = pal[ci]
            ch_char = SHADE[min(ci // 64, 3)]
            d.text((pad + x * cw, pad + y * ch), ch_char, font=font, fill=(int(r), int(g), int(b)))

    os.makedirs(os.path.dirname(args.out) or ".", exist_ok=True)
    img.save(args.out)
    print(f"✅ 预览图已写入 {args.out}（帧 {args.frame}）")


if __name__ == "__main__":
    main()
