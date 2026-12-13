#!/usr/bin/env python3
"""纯录真机输出：A 段=真实启动（命令+菜单+选30），B 段=真实跑完后的致谢画面。"""
import json, os, pty, select, time, signal
COLS, ROWS = 80, 30

def run(name, cmd, after_enter_wait, press, tail):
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
                try: data = os.read(fd, 65536)
                except OSError: return
                if data:
                    events.append([round(time.time() - t0, 4), data.decode("utf-8", "replace")])

    pump(0.7); os.write(fd, b"clear\r"); pump(0.9)
    for ch in cmd:
        os.write(fd, ch.encode()); pump(1/30.0)
    pump(0.25); os.write(fd, b"\r"); pump(after_enter_wait)
    if press:
        os.write(fd, press.encode())
    pump(tail)
    os.write(fd, b"\x03"); pump(0.3)
    os.makedirs("build/cut/real_rec5", exist_ok=True)
    json.dump({"cols": COLS, "rows": ROWS, "events": events},
              open(f"build/cut/real_rec5/{name}.json", "w"))
    print(name, "events:", len(events), "末尾:", events[-1][0] if events else 0)

run("intro", "cd ~/badapple && ./badapple", 3.0, "1", 1.2)
#run("outro", "cd ~/badapple && ./badapple --limit 260", 12.0, None, 1.5)
