#!/usr/bin/env python3
"""从原始 Bad Apple!! 视频逐帧绘制 80x30 字符画帧数据。

输入：640x480 / 30fps / 6572 帧的原版影绘视频。
输出：data/frames.bin（BADP v2，80x30，6572 帧）
      data/frames60.bin（同一画面每帧复制两次，供 60fps 档使用）
"""
import argparse, struct, subprocess, sys
from pathlib import Path

W, H = 80, 30
MAGIC = b"BADP"

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("video")
    ap.add_argument("--out", default="data/frames.bin")
    ap.add_argument("--out60", default="data/frames60.bin")
    ap.add_argument("--fps", type=int, default=30)
    ap.add_argument("--frames", type=int, default=6572)
    args = ap.parse_args()

    cmd = ["ffmpeg", "-v", "error", "-i", args.video,
           "-vf", f"scale={W}:{H}:flags=area,format=gray",
           "-f", "rawvideo", "-pix_fmt", "gray", "-"]
    p = subprocess.Popen(cmd, stdout=subprocess.PIPE)
    raw = p.stdout.read()
    p.wait()
    if p.returncode != 0:
        sys.exit("ffmpeg 失败")
    frame_size = W * H
    count = len(raw) // frame_size
    if args.frames and count > args.frames:
        count = args.frames
        raw = raw[:count * frame_size]
    elif len(raw) % frame_size:
        raw = raw[:count * frame_size]
    if count == 0:
        sys.exit("没有读到帧")

    out = Path(args.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    with open(out, "wb") as f:
        f.write(MAGIC + struct.pack("<HHHI", 2, W, H, count))
        f.write(raw)

    if args.out60:
        out60 = Path(args.out60)
        out60.parent.mkdir(parents=True, exist_ok=True)
        with open(out60, "wb") as f:
            f.write(MAGIC + struct.pack("<HHHI", 2, W, H, count * 2))
            # 每帧重复两次：30fps 源在 60fps 档下按 2 倍帧率播放，时长不变
            buf = bytearray()
            for i in range(count):
                fr = raw[i * frame_size:(i + 1) * frame_size]
                buf += fr
                buf += fr
            f.write(buf)

    print(f"frames={count} size={out.stat().st_size} out60={Path(args.out60).stat().st_size if args.out60 else 0}")

if __name__ == "__main__":
    main()
