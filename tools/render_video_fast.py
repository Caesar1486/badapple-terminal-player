#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""把 frames.bin 渲染成 1920x1080 字符动画视频（与播放器同一套调色板/字符梯度）。

与 render_video.py 同一套规则，但用 numpy 拼帧：整帧一次 gather，不做 2400 次 paste。
用法: python3 tools/render_video_fast.py --data data/frames.bin --audio assets/audio_30.mp3 --out out.mp4
"""
import argparse
import struct
import subprocess
import sys
import time

import numpy as np
from PIL import Image, ImageDraw, ImageFont

SHADE = ["#", "*", ".", " "]
FONT_PATH = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
CW, CH = 24, 36
W, H = 80, 30
CANVAS_W, CANVAS_H = W * CW, H * CH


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
    if data[:4] != b"BADP":
        raise SystemExit("帧数据魔数不符")
    ver, w, h, n = struct.unpack("<HHHI", data[4:14])
    if ver != 2:
        raise SystemExit(f"不支持的数据版本: {ver}")
    bpf = w * h
    stream = np.frombuffer(data[14:14 + bpf * n], dtype=np.uint8)
    return stream.reshape(n, h, w), w, h


def build_sprites(pal):
    font = ImageFont.truetype(FONT_PATH, 26)
    table = np.zeros((4, 256, CH, CW, 3), dtype=np.uint8)
    for si, shade in enumerate(SHADE):
        for luma in range(256):
            cell = Image.new("RGB", (CW, CH), (0, 0, 0))
            d = ImageDraw.Draw(cell)
            color = tuple(int(v) for v in pal[luma])
            bbox = d.textbbox((0, 0), shade, font=font)
            tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
            d.text(((CW - tw) / 2 - bbox[0], (CH - th) / 2 - bbox[1]),
                   shade, font=font, fill=color)
            table[si, luma] = np.asarray(cell)
    return table


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--data", default="data/frames.bin")
    ap.add_argument("--audio", default="assets/audio_30.mp3")
    ap.add_argument("--out", required=True)
    ap.add_argument("--limit", type=int, default=0)
    ap.add_argument("--fps", type=int, default=30)
    args = ap.parse_args()

    frames, w, h = load_frames(args.data)
    if args.limit > 0:
        frames = frames[:args.limit]
    sprites = build_sprites(build_lut())
    print(f"精灵表就绪 {sprites.nbytes/1024/1024:.0f}MB，帧数 {len(frames)}", file=sys.stderr)

    cmd = [
        "ffmpeg", "-y",
        "-f", "rawvideo", "-pix_fmt", "rgb24",
        "-s", f"{CANVAS_W}x{CANVAS_H}", "-r", str(args.fps), "-i", "-",
        "-i", args.audio,
        "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "20", "-preset", "medium",
        "-c:a", "aac", "-b:a", "192k", "-shortest",
        args.out,
    ]
    proc = subprocess.Popen(cmd, stdin=subprocess.PIPE, stderr=subprocess.DEVNULL)

    t0 = time.time()
    n = len(frames)
    for i in range(n):
        f = frames[i]
        shade = (f >> 6).astype(np.uint8)          # 0..3
        tile = sprites[shade, f]                    # (H,W,CH,CW,3)
        img = tile.transpose(0, 2, 1, 3, 4).reshape(CANVAS_H, CANVAS_W, 3)
        proc.stdin.write(np.ascontiguousarray(img).tobytes())
        if i % 500 == 0:
            el = time.time() - t0
            print(f"  {i}/{n}  {el:.0f}s", file=sys.stderr)

    proc.stdin.close()
    rc = proc.wait()
    if rc != 0:
        raise SystemExit(f"ffmpeg 退出码 {rc}")
    print(f"✅ {args.out}（{n} 帧，{time.time()-t0:.0f}s）")


if __name__ == "__main__":
    main()
