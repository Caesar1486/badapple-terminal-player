#!/usr/bin/env python3
"""真实终端录制（贴用户实际用法）：cd ~/badapple && ./badapple，菜单选 30 帧，真跑。"""
import json, os, pty, select, time, signal

COLS, ROWS = 80, 30
OUT = "build/cut/real_rec4"
events = []
t0 = time.time()

pid, fd = pty.fork()
if pid == 0:
    os.chdir(os.path.expanduser("~"))
    os.environ.update(TERM="xterm-256color", LANG="C.UTF-8", COLUMNS=str(COLS), LINES=str(ROWS))
    os.execvp("bash", ["bash", "--noprofile", "--norc", "-i"])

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
os.write(fd, b"clear\r")
pump(0.9)
type_text("cd ~/badapple && ./badapple", cps=30.0)
pump(0.25)
os.write(fd, b"\r")
pump(2.6)            # 菜单出现，停一会儿
os.write(fd, b"1")   # 选 30 帧
pump(1.0)            # 清屏后开始播放
os.write(fd, b"\x03")
pump(0.4)

os.makedirs(OUT, exist_ok=True)
json.dump({"cols": COLS, "rows": ROWS, "events": events}, open(os.path.join(OUT, "events.json"), "w"))
print("events:", len(events), "bytes:", sum(len(e[1]) for e in events), "末尾:", events[-1][0] if events else 0)
