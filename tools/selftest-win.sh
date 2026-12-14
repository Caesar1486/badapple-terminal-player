#!/usr/bin/env bash
# Windows x64 播放器的运行时自检，跑在 GitHub Actions 的 windows-latest（MSYS2）上。
# Windows 版不解析命令行参数，全部通过 BADAPPLE_* 环境变量驱动（与 README 一致）。
# 本机没有 mingw 链接器、没有 wine，这一组断言只能在 Windows runner 上执行。
# 用法: bash tools/selftest-win.sh
set -uo pipefail
cd "$(dirname "$0")/.."

exe=build/badapple.exe
[ -x "$exe" ] || { echo "没有 $exe，先编译"; exit 1; }
[ -s data/frames.bin ] || { echo "没有 data/frames.bin"; exit 1; }

pass=0; fail=0; skip=0
ok()  { echo "PASS  $1"; pass=$((pass+1)); }
bad() { echo "FAIL  $1"; fail=$((fail+1)); }
skp() { echo "SKIP  $1"; skip=$((skip+1)); }

# play <输出文件> <附加环境...> -- 返回退出码
play() {
    local out=$1; shift
    env "$@" "$exe" >"$out" 2>&1
    echo $?
}

echo "== 参数校验（环境变量入口） =="
o=$(mktemp); rc=$(play "$o" BADAPPLE_PLAIN=1 BADAPPLE_START=-1)
if [ "$rc" -ne 0 ] && grep -q "非负十进制整数" "$o"; then ok "负 start 被拒且带文案"; else bad "负 start（退出 $rc）"; sed -n '1,2p' "$o"; fi
rm -f "$o"

o=$(mktemp); rc=$(play "$o" BADAPPLE_PLAIN=1 BADAPPLE_FPS=abc)
[ "$rc" -ne 0 ] && ok "非数字 fps 被拒" || bad "非数字 fps（退出 $rc）"
rm -f "$o"

o=$(mktemp); rc=$(play "$o" BADAPPLE_PLAIN=1 BADAPPLE_LIMIT=-5)
[ "$rc" -ne 0 ] && ok "负 limit 被拒" || bad "负 limit（退出 $rc）"
rm -f "$o"

o=$(mktemp); rc=$(play "$o" BADAPPLE_PLAIN=1 BADAPPLE_START=)
[ "$rc" -ne 0 ] && ok "空 start 被拒" || bad "空 start（退出 $rc）"
rm -f "$o"

o=$(mktemp); rc=$(play "$o" BADAPPLE_PLAIN=1 BADAPPLE_START=7000)
if [ "$rc" -ne 0 ] && grep -q "超出总帧数" "$o"; then ok "start 越界被拒"; else bad "start 越界（退出 $rc）"; fi
rm -f "$o"

echo "== 音频文件 =="
o=$(mktemp); rc=$(play "$o" BADAPPLE_PLAIN=1 BADAPPLE_PCM=no-such.pcm)
if [ "$rc" -ne 0 ] && grep -q "打不开 PCM 文件" "$o"; then ok "显式 BADAPPLE_PCM 缺失报错"; else bad "显式 BADAPPLE_PCM 缺失（退出 $rc）"; fi
rm -f "$o"

echo "== 画面与光标 =="
o=$(mktemp); play "$o" BADAPPLE_FPS=0 BADAPPLE_START=4500 BADAPPLE_LIMIT=1 >/dev/null
if LC_ALL=C grep -q $'\033\[?25l' "$o"; then ok "彩色模式隐藏光标"; else bad "彩色模式没有隐藏光标"; fi
if LC_ALL=C grep -q $'\033\[?25h' "$o"; then ok "退出恢复光标"; else bad "退出没有恢复光标"; fi
if LC_ALL=C sed 's/\x1b\[[0-9;]*[A-Za-z]//g' "$o" | LC_ALL=C tr -d ' .:-=+*#\n' | head -c 1 | grep -q .; then
    bad "出现 8 级字符表以外的字符"
else
    ok "字符集落在 8 级表内"
fi
rm -f "$o"

o=$(mktemp); play "$o" BADAPPLE_PLAIN=1 BADAPPLE_FPS=0 BADAPPLE_START=4500 BADAPPLE_LIMIT=1 >/dev/null
if LC_ALL=C grep -q $'\033\[' "$o"; then bad "--plain 仍输出转义"; else ok "--plain 不输出转义"; fi
rm -f "$o"

echo "== 边界 =="
o=$(mktemp); rc=$(play "$o" BADAPPLE_PLAIN=1 BADAPPLE_FPS=0 BADAPPLE_START=6571 BADAPPLE_LIMIT=10)
n=$(wc -l <"$o")
[ "$rc" -eq 0 ] && [ "$n" -eq 30 ] && ok "start=6571 只剩 1 帧（30 行）" || bad "start=6571（退出 $rc，行数 $n）"
rm -f "$o"

o=$(mktemp); rc=$(play "$o" BADAPPLE_PLAIN=1 BADAPPLE_FPS=0 BADAPPLE_START=6570 BADAPPLE_LIMIT=5000)
n=$(wc -l <"$o")
[ "$rc" -eq 0 ] && [ "$n" -eq 60 ] && ok "limit 越过末尾收在文件尾（60 行）" || bad "limit 越界（退出 $rc，行数 $n）"
rm -f "$o"

o=$(mktemp); rc=$(play "$o" BADAPPLE_PLAIN=1 BADAPPLE_FPS=0 BADAPPLE_LIMIT=0)
n=$(wc -l <"$o")
[ "$rc" -eq 0 ] && [ "$n" -eq 0 ] && ok "limit 0 不播（exit 0）" || bad "limit 0（退出 $rc，行数 $n）"
rm -f "$o"

echo "== 全片 =="
o=$(mktemp); rc=$(play "$o" BADAPPLE_PLAIN=1 BADAPPLE_FPS=0)
n=$(wc -l <"$o")
if [ "$rc" -eq 0 ] && [ "$n" -eq 197160 ]; then ok "全片播完 197160 行、exit 0"; else bad "全片（退出 $rc，行数 $n）"; fi
rm -f "$o"

echo "== 60 帧档 =="
o=$(mktemp); play "$o" BADAPPLE_PLAIN=1 BADAPPLE_FPS=60 BADAPPLE_START=500 BADAPPLE_LIMIT=61 >/dev/null
if build/tools/win64/frames_check.exe "$(cygpath -w "$o")" "$(cygpath -w "$PWD/data/frames60.bin")" 500 61 >/dev/null 2>&1; then
    ok "60fps 画面与帧数据一致"
else
    bad "60fps 画面比对"
fi
rm -f "$o"

echo "-----------------------------------"
echo "PASS $pass  FAIL $fail  SKIP $skip"
[ "$fail" -eq 0 ]