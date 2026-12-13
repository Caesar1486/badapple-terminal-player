#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""8-bit 方波合成 Nyan Cat 前奏（音符取自 nyancat 前奏数据，142 BPM）。"""
import math, struct, wave

SR = 44100
BPM = 142
SIX = 60.0 / BPM / 4          # 十六分音符时长

NOTE = {
    "C": 0, "CS": 1, "D": 2, "DS": 3, "E": 4, "F": 5,
    "FS": 6, "G": 7, "GS": 8, "A": 9, "AS": 10, "B": 11,
}

# 前奏（音名, 时值），16 = 十六分，8 = 八分
INTRO = [
    ("DS5", 16), ("E5", 16), ("FS5", 8), ("B5", 8), ("DS5", 16), ("E5", 16),
    ("FS5", 16), ("B5", 16), ("CS6", 16), ("DS6", 16), ("CS6", 16), ("AS5", 16),
    ("B5", 8), ("FS5", 8), ("DS5", 16), ("E5", 16), ("FS5", 8), ("B5", 8),
    ("CS6", 16), ("AS5", 16), ("B5", 16), ("CS6", 16), ("E6", 16), ("DS6", 16),
    ("E6", 16), ("B5", 16),
]


def freq(name):
    octave = int(name[-1])
    pitch = name[:-1]
    semis = NOTE[pitch] + (octave - 4) * 12 - 9      # A4 = 0
    return 440.0 * (2 ** (semis / 12.0))


def square(f, t, duty=0.5):
    p = (t * f) % 1.0
    return 1.0 if p < duty else -1.0


def build(seconds=3.25):
    n = int(SR * seconds)
    buf = [0.0] * n
    t0 = 0.0
    for name, dur in INTRO:
        d = dur * SIX
        f = freq(name)
        start = int(t0 * SR)
        ln = int(d * SR)
        for i in range(ln):
            idx = start + i
            if idx >= n:
                break
            t = i / SR
            env = min(1.0, i / (0.004 * SR)) * min(1.0, (ln - i) / (0.02 * SR))
            v = square(f, t, 0.5) * 0.5 + square(f / 2, t, 0.5) * 0.18
            buf[idx] += v * env * 0.55
        t0 += d
        if t0 >= seconds:
            break
    # 尾段淡出
    fade = int(0.45 * SR)
    for i in range(fade):
        k = 1.0 - i / fade
        buf[n - fade + i] *= k * k
    peak = max(1e-9, max(abs(v) for v in buf))
    k = 0.82 / peak
    out = bytearray()
    for v in buf:
        s = int(v * k * 32767)
        out += struct.pack("<h", max(-32768, min(32767, s)))
    with wave.open("build/nyan_intro.wav", "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(bytes(out))
    print("wav ok", seconds, "s")


if __name__ == "__main__":
    build()
