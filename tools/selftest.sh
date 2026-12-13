#!/usr/bin/env bash
# 一次跑完三平台的自检。能编的编、能跑的跑、跑不了的只报导入表。
# 用法: bash tools/selftest.sh
set -uo pipefail
cd "$(dirname "$0")/.."

pass=0
fail=0
skip=0

ok()   { echo "PASS  $1"; pass=$((pass+1)); }
bad()  { echo "FAIL  $1"; fail=$((fail+1)); }
skp()  { echo "SKIP  $1"; skip=$((skip+1)); }

echo "== Linux x86_64 =="
if bash tools/build_asm.sh linux >/dev/null 2>&1; then
  ok "构建 build/badapple_asm"
  if python3 tools/verify_frames.py --bin build/badapple_asm --start 500 --count 61; then
    ok "画面 61 帧逐字符对照"
  else
    bad "画面逐字符对照"
  fi
  # 节奏：61 帧 30fps 应在 1.8–2.5 秒之间
  t0=$(date +%s.%N)
  ./build/badapple_asm --plain --start 0 --limit 61 --no-audio >/dev/null 2>&1
  t1=$(date +%s.%N)
  dur=$(python3 -c "print(f'{$t1-$t0:.3f}')")
  python3 -c "import sys; d=$dur; sys.exit(0 if 1.7<=d<=2.8 else 1)" \
    && ok "播放节奏 ${dur}s / 61 帧" || bad "播放节奏 ${dur}s 不在 1.7–2.8s"
else
  bad "Linux 构建"
fi

echo "== 音频（ALSA file 插件） =="
if command -v ffmpeg >/dev/null && [ -f assets/audio_30.mp3 ]; then
  tmp=$(mktemp -d)
  ffmpeg -y -v error -i assets/audio_30.mp3 -f s16le -ac 2 -ar 44100 "$tmp/ref.pcm"
  cat > "$tmp/asound.conf" <<EOF
pcm.null { type null }
pcm.!default { type file slave.pcm "null" file "$tmp/out.raw" format "raw" }
EOF
  ALSA_CONFIG_PATH="$tmp/asound.conf" ./build/badapple_asm \
    --pcm "$tmp/ref.pcm" --device default --start 1000 --limit 10 >/dev/null 2>&1
  if python3 - "$tmp" <<'PY'
import sys, os
t = sys.argv[1]
a = open(os.path.join(t, "out.raw"), "rb").read()
b = open(os.path.join(t, "ref.pcm"), "rb").read()
off = 1000 * 1470 * 4
sys.exit(0 if a and a == b[off:off+len(a)] else 1)
PY
  then ok "音乐字节与音轨一致"; else bad "音乐字节不一致"; fi
  rm -rf "$tmp"
else
  skp "没有 ffmpeg 或音源，跳过音频校验"
fi

echo "== Android aarch64 =="
if [ -n "${ANDROID_NDK:-}" ] && [ -d "${ANDROID_NDK}" ]; then
  if bash tools/build_asm.sh android >/dev/null 2>&1; then
    ok "构建 build/badapple_arm64"
    qemu=${QEMU_AARCH64:-$(command -v qemu-aarch64-static || true)}
    if [ -n "$qemu" ]; then
      python3 tools/verify_frames.py --bin build/badapple_arm64 --runner "$qemu" \
        --start 500 --count 61 && ok "画面 61 帧逐字符对照（qemu）" || bad "安卓画面对照"
    else
      skp "没有 qemu-aarch64-static"
    fi
  else
    bad "安卓构建"
  fi
else
  skp "未设置 ANDROID_NDK"
fi

echo "== Windows x64 =="
if command -v x86_64-w64-mingw32-ld >/dev/null; then
  if bash tools/build_asm.sh windows >/dev/null 2>&1; then
    ok "构建 build/badapple.exe"
    dlls=$(x86_64-w64-mingw32-objdump -p build/badapple.exe | awk '/DLL Name/{print $3}' | sort -u)
    if [ "$dlls" = "KERNEL32.dll" ]; then
      ok "导入表只有 KERNEL32.dll"
    else
      bad "导入表: $dlls"
    fi
  else
    bad "Windows 构建（检查 MINGW_LIB）"
  fi
else
  skp "没有 x86_64-w64-mingw32-ld"
fi

echo "-----------------------------------"
echo "PASS $pass  FAIL $fail  SKIP $skip"
[ "$fail" -eq 0 ]
