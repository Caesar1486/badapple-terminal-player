#!/usr/bin/env python3
"""对照 data/frames.bin，检查播放器打出来的字符画面。

用法:
  python3 tools/verify_frames.py --bin build/badapple_asm --start 500 --count 61
  python3 tools/verify_frames.py --bin build/badapple_arm64 --runner "qemu-aarch64-static" ...

只做一件事：把播放器的 --plain 输出按行拆开，和帧文件解出来的字符逐行比。
行尾空格不参与比较（不同终端宽度下填充不同）。
"""

import argparse
import struct
import subprocess
import sys

HEADER = 14


def load_frames(path):
    with open(path, "rb") as f:
        data = f.read()
    if data[:4] != b"BADP":
        raise SystemExit("不是 BADP 帧文件")
    ver, w, h, n = struct.unpack("<HHHI", data[4:HEADER])
    if ver != 2:
        raise SystemExit(f"帧版本不支持: {ver}")
    size = w * h
    if len(data) != HEADER + size * n:
        raise SystemExit("帧文件长度和头不一致")
    return data, w, h, n


def frame_lines(data, w, h, i, style="ascii"):
    base = HEADER + i * w * h
    out = []
    if style == "rune":
        ramp = " .'`^\",:;Il!i~+_-?][}{1)(|\\/tfjrxnuvczXYUJCLQ0OZmwqpdbkhao*"
        for y in range(h):
            row = data[base + y * w: base + (y + 1) * w]
            out.append("".join(ramp[(v * (len(ramp) - 1) + 127) // 255]
                               for v in row).rstrip())
        return out
    chars = " ░▒█" if style == "block" else " .*#"
    for y in range(h):
        row = data[base + y * w: base + (y + 1) * w]
        out.append("".join(chars[v >> 6] for v in row).rstrip())
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--bin", required=True)
    ap.add_argument("--frames", default="data/frames.bin")
    ap.add_argument("--start", type=int, default=0)
    ap.add_argument("--count", type=int, default=61)
    ap.add_argument("--fps", type=int, default=0, help="大于 0 时传给播放器")
    ap.add_argument("--runner", default="", help="例如 qemu-aarch64-static")
    ap.add_argument("--no-audio", action="store_true", default=True)
    ap.add_argument("--style", choices=("ascii","block","rune","structure"), default="ascii")
    args = ap.parse_args()

    data, w, h, n = load_frames(args.frames)
    if args.start + args.count > n:
        raise SystemExit(f"帧数不够: 总 {n}")

    cmd = [args.bin, "--file", args.frames, "--plain", "--no-audio",
           "--start", str(args.start), "--limit", str(args.count)]
    if args.fps:
        cmd += ["--fps", str(args.fps)]
    if args.runner:
        cmd = args.runner.split() + cmd
    proc = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
    if proc.returncode != 0:
        print(f"FAIL 退出码 {proc.returncode}")
        print(proc.stderr[-500:])
        return 1

    got = [line.rstrip() for line in proc.stdout.split("\n")]
    if got and got[-1] == "":
        got.pop()

    if args.style == "structure":
        want = args.count * h
        if len(got) != want:
            print(f"FAIL 行数 {len(got)} != {want}")
            return 1
        allowed = set(" .'`^\",:;Il!i~+_-?][}{1})(|\\/tfjrxnuvczXYUJCLQ0OZmwqpdbkhao*xXn+")
        for i, line in enumerate(got):
            if len(line) > w:
                print(f"FAIL 第 {i} 行过宽 {len(line)} > {w}")
                return 1
            bad = set(line) - allowed
            if bad:
                print(f"FAIL 第 {i} 行出现未允许字符 {sorted(bad)}")
                return 1
        print(f"OK {w}x{h} {args.count} 帧，{len(got)} 行，行宽/字符集通过")
        return 0

    ref = [line for i in range(args.start, args.start + args.count)
           for line in frame_lines(data, w, h, i, args.style)]

    if len(got) != len(ref):
        print(f"FAIL 行数 {len(got)} != {len(ref)}")
        return 1

    diff = [i for i, (a, b) in enumerate(zip(ref, got)) if a != b]
    if diff:
        i = diff[0]
        print(f"FAIL {len(diff)} 行不一致，首个在第 {i} 行")
        print(f"  期望 {ref[i][:70]!r}")
        print(f"  实际 {got[i][:70]!r}")
        return 1

    print(f"OK {w}x{h} {args.count} 帧，{len(ref)} 行，0 处差异")
    return 0


if __name__ == "__main__":
    sys.exit(main())
