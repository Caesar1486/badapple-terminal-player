#!/usr/bin/env python3
"""由模块化多文件源码平铺生成合并单文件版 main_all.cpp。

用法:
    python3 tools/build_single_file.py
顺序: config -> movie -> renderer -> audio -> player -> args -> main
去除 #pragma once 与内部头文件引用，标准库引用置顶去重。
"""
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / "src"
ORDER = ["config.hpp", "movie.hpp", "renderer.hpp", "audio.hpp",
         "player.hpp", "menu.hpp", "args.hpp"]
MAIN = "main.cpp"


def split(lines):
    std = []
    body = []
    for ln in lines:
        s = ln.strip()
        if s == "#pragma once":
            continue
        if re.match(r'#include\s+"[^"]+"', s):
            continue
        m = re.match(r"#include\s+<([^>]+)>", s)
        if m:
            inc = "#include <" + m.group(1) + ">"
            if inc not in std:
                std.append(inc)
            continue
        body.append(ln.rstrip())
    return std, body


all_std, sections = [], []
for name in ORDER:
    std, body = split((SRC / name).read_text(encoding="utf-8").splitlines())
    for inc in std:
        if inc not in all_std:
            all_std.append(inc)
    sections.append((name, body))

std, main_body = split((SRC / MAIN).read_text(encoding="utf-8").splitlines())
for inc in std:
    if inc not in all_std:
        all_std.append(inc)

out = [
    "// Bad Apple!! 终端字符动画播放器（C++17，零第三方依赖）",
    "// 合并单文件版：由 config/movie/renderer/audio/player/args/main 平铺，供图形化 IDE 直接编译。",
]
out += all_std
out.append("")
for name, body in sections:
    out.append(f"// ===== {name} =====")
    out += body
    out.append("")
out.append(f"// ===== {MAIN} =====")
out += main_body

target = SRC / "single-file" / "main_all.cpp"
target.write_text("\n".join(out).rstrip() + "\n", encoding="utf-8")
print(f"已生成 {target}（{len(out)} 行）")
