#!/usr/bin/env bash
# 三平台 × 30/60 帧自检。能跑的跑，跑不了的只查构建产物。
# 用法: bash tools/selftest.sh
#   需要 ffmpeg；可选 ANDROID_NDK / QEMU_AARCH64 / WINE64
set -uo pipefail
cd "$(dirname "$0")/.."
if [ ! -x build/batool ]; then
  as --64 -o /tmp/batool.o asm/batool/build_asm.S && ld -s -o build/batool /tmp/batool.o || { echo "batool 引导失败"; exit 1; }
fi
if [ ! -s data/frames.bin ] || [ ! -s assets/audio.pcm ]; then bash tools/fetch_assets.sh; fi

build/batool build_tools all >/dev/null 2>&1
pass=0; fail=0; skip=0
ok()  { echo "PASS  $1"; pass=$((pass+1)); }
bad() { echo "FAIL  $1"; fail=$((fail+1)); }
skp() { echo "SKIP  $1"; skip=$((skip+1)); }

echo "== 素材 =="
if command -v ffmpeg >/dev/null; then
  build/media make_pcm 30 >/dev/null 2>&1 && cp assets/audio_30.pcm assets/audio.pcm \
    && ok "assets/audio.pcm" || bad "音轨生成"
else
  [ -f assets/audio.pcm ] && ok "assets/audio.pcm（沿用已有）" || skp "没有 ffmpeg 也没有音轨"
fi
build/batool build_tools linux >/dev/null 2>&1 && ./build/frames60 >/dev/null 2>&1 \
  && ok "data/frames60.bin" || bad "frames60 生成"

echo "== 汇编工具（三平台） =="
for t in frames60 frames_pack frames_check; do
  [ -x "build/$t" ] || bad "x86_64 $t 未构建"
done
if build/batool build_tools android >/dev/null 2>&1; then
  q=${QEMU_AARCH64:-$(command -v qemu-aarch64-static || command -v qemu-aarch64 || true)}
  if [ -x "$q" ]; then
    a=build/tools/aarch64
    if [ ! -s build/plain_500.txt ]; then
      build/batool linux >/dev/null 2>&1 || true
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
if build/batool build_tools windows >/dev/null 2>&1; then
  if command -v wine >/dev/null; then
    ok "Windows 工具已构建（wine 未逐个跑）"
  else
    ok "Windows 工具汇编检查通过（本机无 mingw/wine，未链接）"
  fi
else
  bad "Windows 工具汇编检查"
fi

echo "== Linux x86_64 =="
if build/batool linux >/dev/null 2>&1; then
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


echo "== 参数与边界 =="
if [ -x build/badapple_asm ]; then
  tmpd=$(mktemp -d)
  printf 'BADP\002\000\120\000\036\000\001\000\000\000' > "$tmpd/hdr.bin"
  printf 'BADP\002\000\000\000\000\000\000\000\000\000' > "$tmpd/zero.bin"
  printf 'BADX\002\000\120\000\036\000\001\000\000\000' > "$tmpd/magic.bin"
  printf 'BADP\003\000\120\000\036\000\001\000\000\000' > "$tmpd/ver.bin"
  printf 'BADP\002\000\310\000\144\000\001\000\000\000' > "$tmpd/big.bin"
  head -c 20000 /dev/zero >> "$tmpd/big.bin"
  : > "$tmpd/empty.bin"

  runrc() { "$@" >/dev/null 2>&1; echo $?; }
  chkbad() { name=$1; shift; rc=$(runrc "$@"); [ "$rc" -ne 0 ] && ok "$name" || bad "$name（exit=$rc）"; }
  chkbad "空文件被拒" ./build/badapple_asm --plain --no-audio --file "$tmpd/empty.bin"
  chkbad "全零帧头被拒" ./build/badapple_asm --plain --no-audio --file "$tmpd/zero.bin"
  chkbad "错误 magic 被拒" ./build/badapple_asm --plain --no-audio --file "$tmpd/magic.bin"
  chkbad "非 v2 版本被拒" ./build/badapple_asm --plain --no-audio --file "$tmpd/ver.bin"
  chkbad "缓冲区溢出被拒" ./build/badapple_asm --plain --no-audio --file "$tmpd/big.bin"
  chkbad "未知参数被拒" ./build/badapple_asm --plain --no-audio --fpss 60
  chkbad "start 等于总帧数被拒" ./build/badapple_asm --plain --no-audio --fps 0 --start 6572

  chkmsg() { name=$1; needle=$2; shift 2; o=$("$@" 2>&1); rc=$?
    if [ $rc -ne 0 ] && printf '%s' "$o" | grep -q "$needle"; then ok "$name"
    else bad "$name（exit=$rc，输出=${o:0:40}）"; fi; }
  chkmsg "负 start 被拒" "非负十进制整数" ./build/badapple_asm --plain --no-audio --fps 0 --start -1
  chkmsg "非数字 --fps 被拒" "非负十进制整数" ./build/badapple_asm --plain --no-audio --fps abc --limit 1
  chkmsg "负 --limit 被拒" "非负十进制整数" ./build/badapple_asm --plain --no-audio --fps 0 --limit -5
  chkmsg "空 --start 被拒" "非负十进制整数" ./build/badapple_asm --plain --no-audio --fps 0 --start ""
  chkmsg "显式 --pcm 缺失报错" "打不开 PCM 文件" ./build/badapple_asm --plain --pcm /no/such.pcm --fps 0 --limit 1
  chkmsg "显式 --device 缺失报错" "音频设备打不开" ./build/badapple_asm --plain --device /no/such/dev --fps 0 --limit 1

  o=$(mktemp); ./build/badapple_asm --plain --no-audio --pcm /no/such.pcm --fps 0 --limit 1 >"$o" 2>/dev/null; rc=$?
  [ $rc -eq 0 ] && [ "$(wc -l <"$o")" -eq 30 ] && ok "--no-audio 时不校验 --pcm（静音照播）" || bad "--no-audio 与 --pcm 组合（exit=$rc）"
  rm -f "$o"

  o=$(mktemp); ./build/badapple_asm --no-audio --start 500 --limit 1 >"$o" 2>/dev/null
  if [ "$(head -c 6 "$o")" = "$(printf '\033[?25l')" ] && tail -c 11 "$o" | grep -qF "$(printf '\033[?25h\033[0m\n')"; then
    ok "彩色模式隐藏并恢复光标"
  else
    bad "光标控制缺失（首字节 $(head -c 6 "$o" | od -An -c | tr -s ' ')）"
  fi
  rm -f "$o"
  o=$(mktemp); ./build/badapple_asm --plain --no-audio --start 500 --limit 1 >"$o" 2>/dev/null
  [ "$(head -c 1 "$o")" != "$(printf '\033')" ] && ok "--plain 不输出光标控制" || bad "--plain 混入转义序列"
  rm -f "$o"
  rm -rf "$tmpd"

  o=$(mktemp); ./build/badapple_asm --plain --no-audio --fps 0 --start 6571 >"$o" 2>/dev/null; rc=$?
  n=$(wc -l <"$o")
  [ $rc -eq 0 ] && [ "$n" -eq 30 ] && ok "start=6571 只剩 1 帧（30 行）" || bad "start=6571（exit=$rc 行数=$n）"
  rm -f "$o"
  o=$(mktemp); ./build/badapple_asm --plain --no-audio --fps 0 --limit 0 >"$o" 2>/dev/null; rc=$?
  n=$(wc -l <"$o")
  [ $rc -eq 0 ] && [ "$n" -eq 0 ] && ok "--limit 0 不播（exit 0）" || bad "--limit 0（exit=$rc 行数=$n）"
  rm -f "$o"

  mfail=0; mtotal=0
  for fps in 0 30 60; do
    ff=data/frames.bin; cnt=6572
    [ "$fps" = 60 ] && ff=data/frames60.bin && cnt=13144
    for st in 6570 6571 6572; do
      for lim in 0 1 61; do
        mtotal=$((mtotal+1)); o=$(mktemp)
        ./build/badapple_asm --plain --no-audio --fps "$fps" --file "$ff" --start "$st" --limit "$lim" >"$o" 2>/dev/null; rc=$?
        n=$(wc -l <"$o"); rm -f "$o"
        if [ "$st" -ge "$cnt" ]; then [ $rc -ne 0 ] || mfail=$((mfail+1));
        else
          rem=$((cnt-st)); [ "$lim" -lt "$rem" ] && exp=$((lim*30)) || exp=$((rem*30))
          [ $rc -eq 0 ] && [ "$n" -eq "$exp" ] || mfail=$((mfail+1))
        fi
      done
    done
  done
  [ "$mfail" -eq 0 ] && ok "参数矩阵 $mtotal 组（fps/start/limit）" || bad "参数矩阵 $mtotal 组，失败 $mfail"
fi

echo "== Android aarch64 =="
if [ -n "${ANDROID_NDK:-}" ]; then
  ndk=${ANDROID_NDK:-${ANDROID_NDK_HOME:-$(ls -d /home/user/ndk/android-ndk-* 2>/dev/null | tail -1)}}
if [ -n "$ndk" ] && ANDROID_NDK="$ndk" build/batool android >/dev/null 2>&1; then
    ok "构建 build/badapple_arm64（动态，带 AAudio）"
    readelf -d build/badapple_arm64 | grep -q libaaudio.so \
      && ok "NEEDED libaaudio.so" || bad "没链上 libaaudio"
  else
    bad "安卓动态版构建"
  fi
  if build/batool android-static >/dev/null 2>&1; then
    ok "构建 build/badapple_arm64_static"
    qemu=${QEMU_AARCH64:-$(command -v qemu-aarch64-static || command -v qemu-aarch64 || true)}
    if [ -n "$qemu" ]; then
      for fps in 30 60; do
        ff=data/frames.bin; [ "$fps" = 60 ] && ff=data/frames60.bin
        o=$(mktemp); "$qemu" build/badapple_arm64_static --file "$ff" --plain --no-audio --fps "$fps" \
          --start 500 --limit 61 >"$o" 2>/dev/null
        n=$(wc -l <"$o")
        w=$(awk '{ if (length($0) != 80) c++ } END { print c+0 }' "$o")
        [ "$n" -eq 1830 ] && [ "$w" -eq 0 ] \
          && ok "画面 ${fps}fps（qemu 静态版，行宽）" || bad "安卓 ${fps}fps 画面（行数=$n 异常行=$w）"
        rm -f "$o"
      done
      a1=$(mktemp); "$qemu" build/badapple_arm64_static --plain --start -1 >"$a1" 2>/dev/null; rc=$?
      if [ $rc -ne 0 ] && grep -q '非负十进制整数' "$a1"; then ok "aarch64 负 start 被拒"
      else bad "aarch64 负 start（exit=$rc）"; fi
      a2=$(mktemp); "$qemu" build/badapple_arm64_static --plain --fps abc >"$a2" 2>/dev/null; rc=$?
      if [ $rc -ne 0 ] && grep -q '非负十进制整数' "$a2"; then ok "aarch64 非数字 --fps 被拒"
      else bad "aarch64 非数字 --fps（exit=$rc）"; fi
      a3=$(mktemp); "$qemu" build/badapple_arm64_static --start 500 --limit 1 >"$a3" 2>/dev/null
      if [ "$(head -c 6 "$a3")" = "$(printf '\033[?25l')" ]; then ok "aarch64 隐藏光标"
      else bad "aarch64 未隐藏光标"; fi
      rm -f "$a1" "$a2" "$a3"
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
  if build/batool windows >/dev/null 2>&1; then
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
