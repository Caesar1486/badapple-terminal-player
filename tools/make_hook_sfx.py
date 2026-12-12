#!/usr/bin/env python3
"""开场音效：低频落点 + 极轻风声，全部数学合成，不取外部素材。"""
import os
import numpy as np
from scipy.io import wavfile as wf

os.chdir("/home/user/Doubao/chats/38459872431569922/badapple-cpp")
SR, DUR = 44100, 6.4
OUT = "build/cut/hook_sfx.wav"
os.makedirs("build/cut", exist_ok=True)

n = int(SR * DUR)
t = np.arange(n) / SR
rng = np.random.default_rng(7)


def thump(t0, amp=1.0, f0=96.0, f1=46.0, tau=0.16, dur=0.75):
    m = int(dur * SR)
    i0 = int(t0 * SR)
    k = np.arange(m) / SR
    f = f0 + (f1 - f0) * (1 - np.exp(-k / 0.03))
    ph = 2 * np.pi * np.cumsum(f) / SR
    body = np.sin(ph) * np.exp(-k / tau)
    click = rng.normal(0, 1, m) * np.exp(-k / 0.0025) * 0.25
    click = np.convolve(click, np.ones(9) / 9, mode="same")
    s = (body + click) * amp
    out = np.zeros(n)
    seg = s[: max(0, min(m, n - i0))]
    out[i0:i0 + len(seg)] += seg
    return out


def wind(amp=0.06):
    x = rng.normal(0, 1, n)
    for w in (129, 65, 33):
        x = np.convolve(x, np.ones(w) / w, mode="same")
    env = np.clip(t / 0.9, 0, 1) * np.clip((DUR - t) / 1.4, 0, 1)
    lfo = 0.6 + 0.4 * np.sin(2 * np.pi * 0.23 * t)
    return x * env * lfo * amp


mix = np.zeros(n)
for t0, a, f0, f1 in ((0.15, 0.5, 130, 62), (0.85, 1.0, 96, 44), (1.65, 0.9, 92, 42),
                      (2.06, 0.42, 150, 70), (2.86, 0.35, 130, 66), (3.56, 0.95, 88, 40),
                      (4.16, 0.62, 110, 52), (4.66, 0.5, 104, 50)):
    mix += thump(t0, a, f0, f1)
mix += wind()
mix += np.sin(2 * np.pi * 52 * t) * np.clip((DUR - t) / DUR, 0, 1) * 0.012
mix /= np.max(np.abs(mix)) + 1e-9
mix *= 0.86
amp = np.clip(mix, -0.98, 0.98)
st = np.stack([amp, np.roll(amp, 12) * 0.96], axis=1)
wf.write(OUT, SR, (st * 32767).astype(np.int16))
print(OUT, st.shape)
