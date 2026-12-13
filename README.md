# Bad Apple!! 终端字符播放器（纯汇编）

用汇编把一个 6572 帧、80×30 的字符画序列按 30fps 打到终端里，带真彩色和音频。
仓库里没有 C/C++ 源码，也没有链接 C 运行时：Linux 走系统调用 + ALSA，安卓走系统调用，
Windows 走 kernel32 导入表。

![License](https://img.shields.io/badge/license-MIT-blue.svg)
![Language](https://img.shields.io/badge/asm-x86__64%20%7C%20aarch64-lightgrey.svg)

## 三平台状态

| 平台 | 源码 | 产物 | 状态 |
| --- | --- | --- | --- |
| Linux x86_64 | `asm/x86_64/badapple.S` | `build/badapple_asm` | 本机实测：逐帧字符一致、PCM 字节一致、30fps 节奏准确 |
| Android aarch64 | `asm/aarch64/badapple.S` | `build/badapple_arm64` | 静态 PIE，qemu-aarch64 下实测通过；未上真机 |
| Windows x64 | `asm/win64/badapple.S` | `build/badapple.exe` | 能编译、导入表正确；没有实机运行 |

每个平台一个 `.S` 文件，没有共享库、没有构建系统。

## 构建

Linux（需要 `as`、`ld`、`libasound`）：

```bash
bash tools/build_asm.sh linux
```

Android（需要 NDK）：

```bash
ANDROID_NDK=/path/to/ndk bash tools/build_asm.sh android
```

Windows（需要 `binutils-mingw-w64`，只用到它的链接器）：

```bash
MINGW_LIB=/usr/x86_64-w64-mingw32/lib bash tools/build_asm.sh windows
```

## 运行

```bash
./badapple_asm                            # 从第 0 帧播放到结尾，30fps
./badapple_asm --fps 60                   # 60fps（音频也按这个倍数走）
./badapple_asm --start 3000 --limit 300   # 从第 3000 帧放 300 帧
./badapple_asm --plain                    # 只出字符不出颜色（对照用）
./badapple_asm --no-audio                 # 静音
./badapple_asm --device null              # 换 ALSA 设备，调试时用
```

Windows 版用环境变量代替命令行参数：

```bat
set BADAPPLE_FPS=30
set BADAPPLE_START=0
set BADAPPLE_LIMIT=6572
badapple.exe
```

## 音频

汇编里不做 MP3 解码。先把音轨转成裸 PCM，播放器按视频帧节奏把采样直接写进 ALSA：

```bash
bash tools/make_pcm.sh     # ffmpeg 转 s16le / 立体声 / 44100
```

默认路径 `assets/audio_30.pcm`，找不到就静音播放并在终端提示一句。
30fps 时每帧推 1470 个立体声采样，`snd_pcm_writei` 是阻塞写，节奏由声卡定。

安卓和 Windows 这两份目前只出画面，音频接口（OpenSL ES / waveOut）还没写。

## 数据

`data/frames.bin` 是自定义的 `BADP v2`：4 字节魔数、版本号、宽高、帧数，之后是每帧
`宽 × 高` 字节的亮度索引（80×30 = 2400 字节/帧）。颜色不存，播放时用 7 个锚点做整数插值，
生成 256 级暖色表。字符按亮度四档取 `# * . 空`。

## 实测

Linux x86_64，本机：

- 61 帧 / 2.046 秒，30fps 定时准确
- 900 帧不限速 0.022 秒，纯渲染约 4 万帧/秒，喂 30fps 绰绰有余
- `--plain` 输出与逐帧解码结果逐字符比对一致
- ALSA 写入 31 帧共 182280 字节，与源 PCM 前 182280 字节逐字节相同

Android aarch64，qemu-aarch64 用户态：

- 61 帧 / 2.049 秒，字符逐帧一致
- 该二进制是 static-pie，只用 `openat / fstat / mmap / clock_gettime / clock_nanosleep / write / exit`

Windows：交叉编译出 PE32+，导入表只有 kernel32 的函数，未在实机运行。

## 限制

- 终端宽度不足 80 列时画面会折行；播放器不做自适应缩放。
- 没有音量、暂停、进度条；用 `--start/--limit` 起播，`Ctrl+C` 结束。
- Linux 版链接 `libasound.so.2`；没有声卡时自动转静音，画面继续。

## 许可

代码 MIT。帧数据和音轨仅用于个人学习与演示，版权归原权利人。
