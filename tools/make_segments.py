#!/usr/bin/env python3
"""按帧导出命令段与片尾段用的 PNG（供 ffmpeg 编码）。复用 tools/edit_v2.py 的绘制函数。"""
import os
import sys
import numpy as np
from PIL import Image

ROOT = "/home/user/Doubao/chats/38459872431569922/badapple-cpp"
os.chdir(ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
import edit_v2 as E

for name, fn, total in (("term_frames", E.term_frame, E.TERM_FRAMES),
                        ("outro_frames", E.outro_frame, E.OUTRO_FRAMES)):
    d = os.path.join("build/cut", name)
    os.makedirs(d, exist_ok=True)
    for i in range(total):
        Image.fromarray(fn(i)).save(os.path.join(d, "f%04d.png" % i))
    print(name, total)
