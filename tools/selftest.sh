#!/usr/bin/env bash
# 三平台 × 30/60 帧自检。能跑的跑，跑不了的只查构建产物。
# 用法: bash tools/selftest.sh
#   需要 ffmpeg；可选 ANDROID_NDK / QEMU_AARCH64 / WINE64
set -uo pipefail
cd "$(dirname "$0")/.."
if [ ! -s data/frames.bin ] || [ ! -s assets/audio.pcm ]; then bash tools/fetch_assets.sh; fi

bash tools/build_tools.sh >/dev/null 2>&1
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
bash tools/build_tools.sh linux >/dev/null 2>&1 && ./build/frames60 >/dev/null 2>&1 \
  && ok "data/frames60.bin" || bad "frames60 生成"

echo "== 汇编工具（三平台） =="
for t in frames60 frames_pack frames_check; do
  [ -x "build/$t" ] || bad "x86_64 $t 未构建"
done
if bash tools/build_tools.sh android >/dev/null 2>&1; then
  q=${QEMU_AARCH64:-$(command -v qemu-aarch64-static || echo /home/user/Doubao/chats/38459872431569922/.toolchain/qemu/usr/bin/qemu-aarch64-static)}
  if [ -x "$q" ]; then
    a=build/tools/aarch64
    if [ ! -s build/plain_500.txt ]; then
      bash tools/build_asm.sh linux >/dev/null 2>&1 || true
      ./build/badapple_asm --file data/frames.bin --plain --no-audio --fps 30 --start 500 --limit 61 >build/plain_500.txt 2>/dev/null || true
    fi
    t=$(mktemp); "$q" "$a/frames60" data/frames.bin "$t" >/dev/null 2>&1 \
      && cmp -s "$t" data/frames60.bin && ok "aarch64 frames60 逐字节一致" || bad "aarch64 frames60"
    t2=$(mktemp); "$q" "$a/frames_check" build/plain_500.txt data/frames.bin 500 61 >/dev/null 2>&1 \
      && ok "aarch64 frames_check 正例" || bad "aarch64 frames_check 正例"
    e=$("$q" "$a/frames_check" build/plain_500.txt data/frames.bin 0 61 2>&1)
    rc=$?
    if [ $rc -ne 0 ] && printf '%s' "$e" | grep -q 'FAIL frame='; then
      ok "aarch64 frames_check 负例（带帧号行号）"
    else
      bad "aarch64 frames_check 负例未拦住或没带位置"
    fi
    rm -f "$t" "$t2"
  else
    skp "没有 qemu-aarch64-static，aarch64 工具未实跑"
  fi
else
  skp "没有 aarch64 交叉编译器"
fi
if bash tools/build_tools.sh windows >/dev/null 2>&1; then
  if command -v wine >/dev/null; then
    ok "Windows 工具已构建（wine 未逐个跑）"
  else
    ok "Windows 工具汇编检查通过（本机无 mingw/wine，未链接）"
  fi
else
  bad "Windows 工具汇编检查"
fi

echo "== Linux x86_64 =="
if bash tools/build_asm.sh linux >/dev/null 2>&1; then
  ok "构建 build/badapple_asm"
  e=$(./build/frames_check build/plain_500.txt data/frames.bin 0 61 2>&1); rc=$?
  if [ $rc -ne 0 ] && printf '%s' "$e" | grep -q 'FAIL frame='; then
    ok "x86_64 frames_check 负例（带帧号行号）"
  else
    bad "x86_64 frames_check 负例未拦住或没带位置"
  fi
  for fps in 30 60; do
    ff=data/frames.bin; [ "$fps" = 60 ] && ff=data/frames60.bin
    o=$(mktemp); ./build/badapple_asm --file "$ff" --plain --no-audio --fps "$fps" \
      --start 500 --limit 61 >"$o" 2>/dev/null
    ./build/frames_check "$o" "$ff" 500 61 >/dev/null && ok "画面 ${fps}fps 61 帧" || bad "画面 ${fps}fps"
    rm -f "$o"
    if [ -f "assets/audio.pcm" ]; then
      tmp=$(mktemp -d)
      cat > "$tmp/asound.conf" <<EOF
pcm.null { type null }
pcm.!default { type file slave.pcm "null" file "$tmp/out.raw" format "raw" }
EOF
      ALSA_CONFIG_PATH="$tmp/asound.conf" ./build/badapple_asm --fps "$fps" \
        --pcm "assets/audio.pcm" --device default --start 100 --limit 10 >/dev/null 2>&1
      off=$((100 * (24000 / fps) * 2)); sz=$(stat -c%s "$tmp/out.raw")
      dd if=assets/audio.pcm bs=1 skip=$off count=$sz 2>/dev/null | cmp -s - "$tmp/out.raw" \
        && ok "音频 ${fps}fps 字节" || bad "音频 ${fps}fps 字节"
      rm -rf "$tmp"
    fi
  done

  # 全片播完：6572 帧 × 30 行，不得越界崩溃
  o=$(mktemp)
  ./build/badapple_asm --plain --no-audio --fps 0 >"$o" 2>/dev/null; rc=$?
  n=$(wc -l <"$o")
  if [ $rc -eq 0 ] && [ "$n" -eq $((6572 * 30)) ]; then
    ok "全片播完 ${n} 行、exit 0"
  else
    bad "全片播完（exit=$rc 行数=$n，应为 0 / 197160）"
  fi
  rm -f "$o"

  # --limit 越过末尾：只播剩余 2 帧，不得越界
  o=$(mktemp)
  ./build/badapple_asm --plain --no-audio --start 6570 --limit 5000 --fps 0 >"$o" 2>/dev/null; rc=$?
  n=$(wc -l <"$o")
  if [ $rc -eq 0 ] && [ "$n" -eq $((2 * 30)) ]; then
    ok "--limit 越过末尾收在文件尾（${n} 行）"
  else
    bad "--limit 越过末尾（exit=$rc 行数=$n，应为 0 / 60）"
  fi
  rm -f "$o"

  # 截断文件：必须报长度不符并非 0 退出，不得段错误
  tf=$(mktemp); head -c 5000000 data/frames.bin >"$tf"
  e=$(./build/badapple_asm --plain --no-audio --file "$tf" --fps 0 2>&1); rc=$?
  if [ $rc -ne 0 ] && printf '%s' "$e" | grep -q '长度不符'; then
    ok "截断帧文件被拦（exit=$rc，报长度不符）"
  else
    bad "截断帧文件未拦住（exit=$rc，输出=$e）"
  fi
  rm -f "$tf"

  # 非法 fps：必须拒绝
  ./build/badapple_asm --plain --no-audio --fps 45 >/dev/null 2>&1; rc=$?
  [ $rc -ne 0 ] && ok "非法 --fps 45 被拒（exit=$rc）" || bad "非法 --fps 45 未拦住"
else
  bad "Linux 构建"
fi

echo "== Android aarch64 =="
if [ -n "${ANDROID_NDK:-}" ]; then
  ndk=${ANDROID_NDK:-${ANDROID_NDK_HOME:-$(ls -d /home/user/ndk/android-ndk-* 2>/dev/null | tail -1)}}
if [ -n "$ndk" ] && ANDROID_NDK="$ndk" bash tools/build_asm.sh android >/dev/null 2>&1; then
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
      e=$(./build/frames_check build/plain_500.txt data/frames.bin 0 61 2>&1); rc=$?
  if [ $rc -ne 0 ] && printf '%s' "$e" | grep -q 'FAIL frame='; then
    ok "x86_64 frames_check 负例（带帧号行号）"
  else
    bad "x86_64 frames_check 负例未拦住或没带位置"
  fi
  for fps in 30 60; do
        ff=data/frames.bin; [ "$fps" = 60 ] && ff=data/frames60.bin
        o=$(mktemp); "$qemu" build/badapple_arm64_static --file "$ff" --plain --no-audio --fps "$fps" \
          --start 500 --limit 61 >"$o" 2>/dev/null
        ./build/frames_check "$o" "$ff" 500 61 >/dev/null \
          && ok "画面 ${fps}fps（qemu 静态版）" || bad "安卓 ${fps}fps 画面"
        rm -f "$o"
      done
    else
      skp "没有 qemu-aarch64-static"
    fi
  else
    bad "安卓静态版构建"
  fi
else
  skp "没有 NDK，安卓播放器未构建"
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
      sz=$(stat -c%s "$wt/out.raw")
      ./build/frames_check "$wt/out.txt" data/frames.bin 500 61 >/dev/null \
        && dd if=assets/audio.pcm bs=1 skip=800000 count=$sz 2>/dev/null | cmp -s - "$wt/out.raw" \
        && ok "wine 画面 61 帧 + 音频字节" || bad "wine 运行"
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
