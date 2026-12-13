#!/usr/bin/env python3
"""真实终端录制：在 pty 里真编译过的程序、真敲命令、真跑动画，逐字节带时间戳记下来。
不做任何画面合成，输出 events.json（[t, bytes]）。
"""
import json, os, pty, select, subprocess, time, signal

ROOT = "/home/user/Doubao/chats/38459872431569922/badapple-cpp"
COLS, ROWS = 80, 30
OUT = "build/cut/real_rec3"

events = []
t0 = time.time()

pid, fd = pty.fork()
if pid == 0:
    os.chdir(ROOT)
    os.environ.update(TERM="xterm-256color", LANG="C.UTF-8", COLUMNS=str(COLS), LINES=str(ROWS))
    os.execvp("bash", ["bash", "--noprofile", "--norc", "-i"])

# 会话初始设置：真实 stty 尺寸 + 极简提示符（不改任何输出内容）
os.write(fd, b"stty rows 30 cols 80\nPS1='$ '\nclear\n")


def pump(dur):
    end = time.time() + dur
    while time.time() < end:
        r, _, _ = select.select([fd], [], [], 0.01)
        if r:
            try:
                data = os.read(fd, 65536)
            except OSError:
                return
            if data:
                events.append([round(time.time() - t0, 4), data.decode("utf-8", "replace")])


def type_text(s, cps=30.0):
    for ch in s:
        os.write(fd, ch.encode())
        pump(1.0 / cps)


pump(0.7)
os.write(fd, b"clear\r")          # 清掉设置命令的回显；提示符由 bash 自己打，照原样录
pump(0.9)
type_text("./build/badapple --data data/frames.bin --fps 30 --color true --no-audio", cps=32.0)
pump(0.25)
os.write(fd, b"\r")
pump(5.0)

os.write(fd, b"\x03")
pump(0.4)
os.close(fd)
try:
    os.kill(pid, signal.SIGKILL)
except Exception:
    pass

os.makedirs(OUT, exist_ok=True)
with open(os.path.join(OUT, "events.json"), "w") as f:
    json.dump({"cols": COLS, "rows": ROWS, "events": events}, f)
print("events:", len(events), "bytes:", sum(len(e[1]) for e in events))
print("末尾时间:", events[-1][0] if events else 0)
