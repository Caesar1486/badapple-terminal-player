#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Bad Apple!! 伪彩色帧生成器（BADP v2）
源片为纯黑白，本工具按亮度做暖色调伪彩色映射，打包成紧凑二进制帧数据。

二进制格式（小端，v2）:
  magic   4 字节  "BADP"
  u16     版本 = 2
  u16     宽 (80)
  u16     高 (30)
  u32     帧数
  像素流  每像素 1 字节 = 亮度 0..255（0 最暗 / 255 最亮），行优先。
  颜色由播放器端内置伪彩色 LUT 按亮度映射，字符按亮度选梯度。
"""
import argparse
import os
import struct
import subprocess
import sys
import tempfile
from PIL import Image
import numpy as np

W, H = 80, 30

# 伪彩色 LUT 锚点：(亮度 0..1, R, G, B) 暖调（暗→深红棕，亮→暖白）
LUT_ANCHORS = [
    (0.00,  59,  10,  10),
    (0.18, 122,  31,  31),
    (0.38, 181,  70,  46),
    (0.58, 217, 130,  74),
    (0.75, 232, 176, 106),
    (0.88, 242, 217, 168),
    (1.00, 251, 243, 226),
]

DARK_MEAN = 12.0  # 整帧平均亮度低于此值视为黑场，整帧留白


def build_lut() -> np.ndarray:
    """生成 256 级 RGB 伪彩色 LUT（线性插值锚点）。"""
    xs = np.array([a[0] for a in LUT_ANCHORS])
    rs = np.array([a[1] for a in LUT_ANCHORS])
    gs = np.array([a[2] for a in LUT_ANCHORS])
    bs = np.array([a[3] for a in LUT_ANCHORS])
    idx = np.linspace(0, 1, 256)
    lut = np.stack([
        np.interp(idx, xs, rs),
        np.interp(idx, xs, gs),
        np.interp(idx, xs, bs),
    ], axis=1).astype(np.uint8)
    return lut


LUT = build_lut()


def frame_luma(im: Image.Image) -> np.ndarray:
    g = im.convert("L").resize((W, H), Image.LANCZOS)
    return np.asarray(g, dtype=np.uint8).copy()


def mean_luma(l: np.ndarray) -> float:
    return float(l.mean())


def render_text(l: np.ndarray) -> str:
    grad = "@#*+=-:. "
    out = []
    for row in l:
        line = []
        for v in row:
            line.append(grad[min(int(v / 256 * len(grad)), len(grad) - 1)])
        out.append("".join(line))
    return "\n".join(out)


def extract_video(src: str, workdir: str) -> list:
    pattern = os.path.join(workdir, "f%04d.png")
    subprocess.run(
        ["ffmpeg", "-i", src, "-vf", f"scale={W}:{H},format=gray",
         "-q:v", "2", pattern],
        check=True, capture_output=True,
    )
    return sorted(os.path.join(workdir, f) for f in os.listdir(workdir) if f.endswith(".png"))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", required=True, help="视频文件(mp4) 或 PNG 帧目录")
    ap.add_argument("--out", default="data/frames.bin")
    ap.add_argument("--frame", type=int, default=None, help="只打印第 N 帧字符画(1-based)")
    args = ap.parse_args()

    tmpdir = None
    if os.path.isdir(args.src):
        files = sorted(os.path.join(args.src, f) for f in os.listdir(args.src) if f.lower().endswith(".png"))
    else:
        tmpdir = tempfile.mkdtemp(prefix="ba-frames-")
        files = extract_video(args.src, tmpdir)

    if not files:
        print("未找到帧", file=sys.stderr)
        sys.exit(1)

    frames = []
    for f in files:
        l = frame_luma(Image.open(f))
        if mean_luma(l) < DARK_MEAN:
            l.fill(232)  # 黑场：近亮，终端整屏留白
        frames.append(l)

    if args.frame is not None:
        if not (1 <= args.frame <= len(frames)):
            print(f"帧号超出范围 1..{len(frames)}", file=sys.stderr)
            sys.exit(1)
        print(render_text(frames[args.frame - 1]))
        return

    os.makedirs(os.path.dirname(args.out) or ".", exist_ok=True)
    with open(args.out, "wb") as f:
        f.write(struct.pack("<4sHHHI", b"BADP", 2, W, H, len(frames)))
        for l in frames:
            f.write(l.tobytes())

    size = os.path.getsize(args.out)
    print(f"✅ 已写入 {args.out}: {len(frames)} 帧, {W}x{H}, {size/1024/1024:.2f} MB")


if __name__ == "__main__":
    main()

