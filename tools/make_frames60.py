#!/usr/bin/env python3
"""把 data/frames.bin 每帧复制一份，生成 60fps 用的 data/frames60.bin。

帧数不变、时长不变：同一张画面连续输出两次，60fps 下正好是原来的两倍时长。
"""
import struct, sys
src = sys.argv[1] if len(sys.argv) > 1 else "data/frames.bin"
dst = sys.argv[2] if len(sys.argv) > 2 else "data/frames60.bin"
data = open(src, "rb").read()
if data[:4] != b"BADP":
    raise SystemExit("不是 BADP 文件")
ver, w, h, n = struct.unpack("<HHHI", data[4:14])
size = w * h
body = data[14:]
out = bytearray(data[:10]) + struct.pack("<I", n * 2)
for i in range(n):
    frame = body[i*size:(i+1)*size]
    out += frame + frame
open(dst, "wb").write(out)
print(dst, len(out), "字节", n * 2, "帧")
