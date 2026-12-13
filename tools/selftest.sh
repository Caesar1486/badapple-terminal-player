#!/usr/bin/env bash
# 三平台 × 30/60 帧自检。能跑的跑，跑不了的只查构建产物。
# 用法: bash tools/selftest.sh
#   需要 ffmpeg；可选 ANDROID_NDK / QEMU_AARCH64 / WINE64
set -uo pipefail
cd "$(dirname "$0")/.."
if [ ! -s data/frames.bin ] || [ ! -s assets/audio.pcm ]; then bash tools/fetch_assets.sh; fi

pass=0; fail=0; skip=0
ok()  { echo "PASS  $1"; pass=$((pass+1)); }
bad() { echo "FAIL  $1"; fail=$((fail+1)); }
skp() { echo "SKIP  $1"; skip=$((skip+1)); }

echo "== 素材 =="
if command -v ffmpeg >/dev/null; then
  bash tools/make_pcm.sh 30 >/dev/null 2>&1 && cp assets/audio_30.pcm assets/audio.pcm \
    && ok "assets/audio.pcm" || bad "音轨生成"
else
  [ -f assets/audio.pcm ] && ok "assets/audio.pcm（沿用已有）" || skp "没有 ffmpeg 也没有音轨"
fi
bash tools/build_tools.sh >/dev/null 2>&1 && build/frames60 >/dev/null 2>&1 \
  && ok "data/frames60.bin" || bad "frames60 生成"

echo "== Linux x86_64 =="
if bash tools/build_asm.sh linux >/dev/null 2>&1; then
  ok "构建 build/badapple_asm"
  for fps in 30 60; do
    ff=data/frames.bin; [ "$fps" = 60 ] && ff=data/frames60.bin
    python3 tools/verify_frames.py --bin build/badapple_asm --frames "$ff" --fps "$fps" \
      --start 500 --count 61 >/dev/null && ok "画面 ${fps}fps 61 帧" || bad "画面 ${fps}fps"
    if [ -f "assets/audio.pcm" ]; then
      tmp=$(mktemp -d)
      cat > "$tmp/asound.conf" <<EOF
pcm.null { type null }
pcm.!default { type file slave.pcm "null" file "$tmp/out.raw" format "raw" }
EOF
      ALSA_CONFIG_PATH="$tmp/asound.conf" ./build/badapple_asm --fps "$fps" \
        --pcm "assets/audio.pcm" --device default --start 100 --limit 10 >/dev/null 2>&1
      python3 - "$tmp" "$fps" <<'PY' && ok "音频 ${fps}fps 字节" || bad "音频 ${fps}fps 字节"
import sys, os
t, fps = sys.argv[1], int(sys.argv[2])
a = open(os.path.join(t, "out.raw"), "rb").read()
b = open("assets/audio.pcm", "rb").read()
off = 100 * (24000 // fps) * 2
sys.exit(0 if a and a == b[off:off+len(a)] else 1)
PY
      rm -rf "$tmp"
    fi
  done
else
  bad "Linux 构建"
fi

echo "== Android aarch64 =="
if [ -n "${ANDROID_NDK:-}" ]; then
  if bash tools/build_asm.sh android >/dev/null 2>&1; then
    ok "构建 build/badapple_arm64（动态，带 AAudio）"
    readelf -d build/badapple_arm64 | grep -q libaaudio.so \
      && ok "NEEDED libaaudio.so" || bad "没链上 libaaudio"
  else
    bad "安卓动态版构建"
  fi
  if bash tools/build_asm.sh android-static >/dev/null 2>&1; then
    ok "构建 build/badapple_arm64_static"
    qemu=${QEMU_AARCH64:-$(command -v qemu-aarch64-static || true)}
    if [ -n "$qemu" ]; then
      for fps in 30 60; do
        ff=data/frames.bin; [ "$fps" = 60 ] && ff=data/frames60.bin
        python3 tools/verify_frames.py --bin build/badapple_arm64_static --runner "$qemu" \
          --frames "$ff" --fps "$fps" --start 500 --count 61 --style structure >/dev/null \
          && ok "画面 ${fps}fps 结构（qemu 静态版）" || bad "安卓 ${fps}fps 画面"
      done
    else
      skp "没有 qemu-aarch64-static"
    fi
  else
    bad "安卓静态版构建"
  fi
else
  skp "未设置 ANDROID_NDK"
fi

echo "== Windows x64 =="
if command -v x86_64-w64-mingw32-ld >/dev/null; then
  if bash tools/build_asm.sh windows >/dev/null 2>&1; then
    ok "构建 build/badapple.exe"
    dlls=$(x86_64-w64-mingw32-objdump -p build/badapple.exe | awk '/DLL Name/{print $3}' | sort -u | tr '\n' ' ')
    [ "$dlls" = "KERNEL32.dll WINMM.dll " ] && ok "导入表 $dlls" || bad "导入表 $dlls"
    if [ -n "${WINE64:-}" ] && [ -x "${WINE64}" ]; then
      mkdir -p build; wt=$(mktemp -d "$PWD/build/tmp.XXXXXX")
      mkdir -p "$wt/data" "$wt/assets"
      cp build/badapple.exe "$wt/"
      cp data/frames.bin data/frames60.bin "$wt/data/"
      cp assets/audio.pcm "$wt/assets/"
      cat > "$wt/asound.conf" <<EOF
pcm.null { type null }
pcm.!default { type file slave.pcm "null" file "$wt/out.raw" format "raw" }
EOF
      ( cd "$wt" && WINEDEBUG=-all ALSA_CONFIG_PATH="$wt/asound.conf" \
        BADAPPLE_PLAIN=1 BADAPPLE_FPS=30 BADAPPLE_START=500 BADAPPLE_LIMIT=61 \
        timeout 300 "$WINE64" badapple.exe > out.txt 2>/dev/null )
      python3 - "$wt" <<'PY' && ok "wine 画面 61 帧 + 音频字节" || bad "wine 运行"
import sys, struct, os
t = sys.argv[1]
d = open("data/frames.bin", "rb").read()
_, w, h, n = struct.unpack("<HHHI", d[4:14]); off = 14
def rows(i):
    b = d[off+i*w*h: off+(i+1)*w*h]
    return [''.join(' ' if v < 64 else '.' if v < 128 else '*' if v < 192 else '#'
                    for v in b[y*w:(y+1)*w]).rstrip() for y in range(h)]
ref = [l for i in range(500, 561) for l in rows(i)]
got = [l.rstrip() for l in open(os.path.join(t, "out.txt"), errors="replace").read().split("\n")]
if got and got[-1] == "": got.pop()
if got != ref:
    sys.exit(1)
a = open(os.path.join(t, "out.raw"), "rb").read()
b = open("assets/audio.pcm", "rb").read()
off = 500 * (24000 // 30) * 2
sys.exit(0 if a and a == b[off:off+len(a)] else 1)
PY
      rm -rf "$wt"
    else
      skp "未设置 WINE64"
    fi
  else
    bad "Windows 构建"
  fi
else
  skp "没有 x86_64-w64-mingw32-ld"
fi

echo "-----------------------------------"
echo "PASS $pass  FAIL $fail  SKIP $skip"
[ "$fail" -eq 0 ]
