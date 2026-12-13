# Bad Apple!! 终端字符播放器（纯汇编）

6572 帧、80×30 的字符画，按 30fps 打进终端，带真彩色；Linux 版带原曲。
三个平台各一个 `.S` 文件，没有 C/C++ 源码，也不链接 C 运行时。

![License](https://img.shields.io/badge/license-MIT-blue.svg)
![Language](https://img.shields.io/badge/asm-x86__64%20%7C%20aarch64-lightgrey.svg)

## 直接跑，不用编译

三个压缩包都自带帧数据，解压就能放。

**Linux x86_64**

```bash
curl -LO https://github.com/Caesar1486/badapple-terminal-player/releases/download/v4/badapple-linux-x86_64.tar.gz \
  && tar xzf badapple-linux-x86_64.tar.gz && ./badapple_asm
```

要声音再补一个音频包（36MB，解出来是 `assets/audio_30.pcm`）：

```bash
curl -LO https://github.com/Caesar1486/badapple-terminal-player/releases/download/v4/badapple-audio-pcm.tar.gz \
  && tar xzf badapple-audio-pcm.tar.gz && ./badapple_asm
```

**安卓（Termux，arm64）**

```bash
curl -LO https://github.com/Caesar1486/badapple-terminal-player/releases/download/v4/badapple-android-arm64.tar.gz \
  && tar xzf badapple-android-arm64.tar.gz && chmod +x badapple_arm64 && ./badapple_arm64
```

**Windows 10/11（x64）**

```powershell
curl.exe -LO https://github.com/Caesar1486/badapple-terminal-player/releases/download/v4/badapple-windows-x64.zip
tar -xf badapple-windows-x64.zip
.\badapple.exe
```

## 环境要求

| 平台 | 系统 | 依赖 | 终端 |
| --- | --- | --- | --- |
| Linux x86_64 | 任意主流发行版，glibc | `libasound2`（没声卡也能跑，自动静音） | ≥ 80 列，UTF-8，支持 24 位色 |
| 安卓 arm64 | Android 7+，Termux | 无，静态链接，不需要 root | 双指缩小字体到 80 列 |
| Windows x64 | Windows 10 / 11 | 无，只调 kernel32 | 控制台窗口 ≥ 80 列，需支持 VT 转义 |

列宽不够会折行，画面会乱。Linux 下 `tput cols` 看列数，不够就把字体调小或窗口拉宽。

## 声音

只有 Linux 版接了声音：`tools/make_pcm.sh` 用 ffmpeg 把 mp3 转成裸 PCM（s16le / 立体声 / 44100），
播放时按帧节奏写进 ALSA，30fps 每帧 1470 个采样。安卓（AAudio）和 Windows（waveOut）还没接。

## 命令行

```bash
./badapple_asm                            # 从头放到尾，30fps
./badapple_asm --fps 60                   # 画面 60fps；音轨要另配，否则不同步
./badapple_asm --start 3000 --limit 300   # 从第 3000 帧放 300 帧
./badapple_asm --plain                    # 只出字符，不出颜色
./badapple_asm --no-audio                 # 静音
./badapple_asm --pcm 别的音轨.pcm          # 换音轨
./badapple_asm --device null              # 换 ALSA 设备
```

Windows 版用环境变量：`BADAPPLE_FILE`、`BADAPPLE_FPS`、`BADAPPLE_START`、`BADAPPLE_LIMIT`、`BADAPPLE_PLAIN`。

## 从源码构建

```bash
bash tools/build_asm.sh linux      # as + ld + libasound
bash tools/build_asm.sh windows    # 需要 binutils-mingw-w64，MINGW_LIB 指向它的 lib 目录
ANDROID_NDK=/path/to/ndk bash tools/build_asm.sh android
```

产物在 `build/`，打包发行文件用 `bash tools/package.sh`。

## 自检

```bash
bash tools/selftest.sh
```

它会把三个平台都编一遍，Linux 和安卓各跑 61 帧跟 `data/frames.bin` 逐字符对照，
Linux 再验一遍音频字节，Windows 只查导入表（这台机器没有 Windows 环境）。

```
PASS  构建 build/badapple_asm
PASS  画面 61 帧逐字符对照
PASS  播放节奏 2.053s / 61 帧
PASS  音乐字节与音轨一致
PASS  构建 build/badapple_arm64
PASS  画面 61 帧逐字符对照（qemu）
PASS  构建 build/badapple.exe
PASS  导入表只有 KERNEL32.dll
PASS 8  FAIL 0  SKIP 0
```

## 数据格式

`data/frames.bin` 是 `BADP` v2：4 字节魔数、u16 版本、u16 宽、u16 高、u32 帧数，
之后每帧 2400 字节（80×30 的亮度索引）。颜色不存，播放时用 7 个锚点做整数插值生成
256 级暖色表，字符按亮度分四档 `# * . 空`。

## 实测记录

| 项目 | 结果 |
| --- | --- |
| Linux 61 帧 | 2.053s，1830 行，与帧文件 0 差异 |
| Linux 900 帧不限速 | 0.022s，约 4 万帧/秒渲染余量 |
| Linux 音频 | ALSA 写入 182,280 字节，与源 PCM 逐字节相同 |
| 安卓 61 帧（qemu-aarch64） | 2.06s，0 差异 |
| Windows | PE32+ 编译通过，导入表仅 KERNEL32.dll，未在实机运行 |

## 成片

各个版本都在 [成片归档](https://github.com/Caesar1486/badapple-terminal-player/releases/tag/v5) 里。

## 许可

代码 MIT。帧数据和音轨仅用于个人学习与演示，版权归原权利人。
