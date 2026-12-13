# Bad Apple!! 终端字符播放器

不靠浏览器，也不装框架：一条命令，在终端里放完 3 分 39 秒的《Bad Apple!!》。
6572 帧、80×30 字符画，原曲同步。Linux、Windows、安卓各一个汇编文件，30/60 帧两档，解压即放。

![License](https://img.shields.io/badge/license-MIT-blue.svg)
![Language](https://img.shields.io/badge/asm-x86__64%20%7C%20aarch64-lightgrey.svg)

## 直接跑

六个包，三平台 × 30/60 帧，每个都自带帧数据和两档音轨，解压就能放，菜单里选哪档都有声。
不带参数启动会先出菜单：`1` 播 30 帧，`2` 播 60 帧，`3` 退出。

**Linux x86_64**

```bash
# 30 帧
curl -LO https://github.com/Caesar1486/badapple-terminal-player/releases/download/v7/badapple-linux-x86_64-30fps.tar.gz
tar xzf badapple-linux-x86_64-30fps.tar.gz && ./badapple_asm            # 出菜单，按 1

# 60 帧
curl -LO https://github.com/Caesar1486/badapple-terminal-player/releases/download/v7/badapple-linux-x86_64-60fps.tar.gz
tar xzf badapple-linux-x86_64-60fps.tar.gz && ./badapple_asm            # 出菜单，按 2
```

**安卓（Termux，arm64）**

```bash
# 30 帧
curl -LO https://github.com/Caesar1486/badapple-terminal-player/releases/download/v7/badapple-android-arm64-30fps.tar.gz
tar xzf badapple-android-arm64-30fps.tar.gz && chmod +x badapple_arm64 && ./badapple_arm64         # 出菜单，按 1

# 60 帧
curl -LO https://github.com/Caesar1486/badapple-terminal-player/releases/download/v7/badapple-android-arm64-60fps.tar.gz
tar xzf badapple-android-arm64-60fps.tar.gz && chmod +x badapple_arm64 && ./badapple_arm64         # 出菜单，按 2
```

**Windows 10/11 x64**

```powershell
# 30 帧
curl.exe -LO https://github.com/Caesar1486/badapple-terminal-player/releases/download/v7/badapple-windows-x64-30fps.zip
tar -xf badapple-windows-x64-30fps.zip && .\badapple.exe            # 出菜单，按 1

# 60 帧
curl.exe -LO https://github.com/Caesar1486/badapple-terminal-player/releases/download/v7/badapple-windows-x64-60fps.zip
tar -xf badapple-windows-x64-60fps.zip && .\badapple.exe            # 出菜单，按 2
```

## 环境要求

| 平台 | 系统 | 依赖 | 声音 | 终端 |
| --- | --- | --- | --- | --- |
| Linux x86_64 | glibc ≥ 2.17（CentOS 7 / Ubuntu 16.04 起） | `libasound2` | ALSA，直推 PCM | ≥ 80 列，UTF-8，24 位色 |
| 安卓 arm64 | Android 8.0+ 有声；更老的系统用 static 版看画面 | 无 | AAudio | ≥ 80 列，缩小字体 |
| Windows x64 | Windows 10 1809+ / 11 | 无 | waveOut（winmm） | ≥ 80 列，支持 VT |

列宽不够会折行。Linux 用 `tput cols` 看列数。

安卓包里有 `badapple_arm64_static`，老系统没有 AAudio 时用它，只有画面没有声音。

## 声音怎么走

音轨提前用 ffmpeg 转成裸 PCM（s16le / 立体声 / 44100），播放器按帧切块送给系统：

- Linux：`snd_pcm_writei`，30fps 每帧 1470 个采样，60fps 每帧 735 个
- Windows：`waveOutWrite`，整条音轨一次交给声卡
- 安卓：`AAudioStream_write`，每帧一块

帧率换了音轨也跟着换：30fps 配 `assets/audio_30.pcm`，60fps 配 `assets/audio_60.pcm`。

## 命令行

```bash
./badapple_asm --fps 60                   # 帧率
./badapple_asm --start 3000 --limit 300   # 从第 3000 帧放 300 帧
./badapple_asm --plain                    # 只出字符，不出颜色
./badapple_asm --no-audio                 # 静音
./badapple_asm --pcm 别的音轨.pcm          # 换音轨
./badapple_asm --device null              # 换 ALSA 设备
```

Windows 用环境变量：`BADAPPLE_FPS`、`BADAPPLE_START`、`BADAPPLE_LIMIT`、`BADAPPLE_PLAIN`、`BADAPPLE_FILE`、`BADAPPLE_PCM`。

## 从源码构建

```bash
bash tools/build_asm.sh linux            # as + ld + libasound
bash tools/build_asm.sh windows          # binutils-mingw-w64，MINGW_LIB 指向它的 lib
ANDROID_NDK=/path/to/ndk bash tools/build_asm.sh android         # 动态链接 libaaudio，有声
ANDROID_NDK=/path/to/ndk bash tools/build_asm.sh android-static  # 静态，无声，自检用
bash tools/package.sh                    # 打六个发行包
```

## 自检

```bash
bash tools/selftest.sh
```

Linux 和安卓各跑 30/60 两档 61 帧，跟 `data/frames.bin` 逐字符对照；
Linux 再验两档音频字节；Windows 查导入表。设了 `WINE64` 的话，Windows 版会在 wine 里
真跑一遍并核对音频字节。

## 实测记录

| 项目 | 结果 |
| --- | --- |
| Linux 30fps 61 帧 | 2.053s，1830 行，0 差异 |
| Linux 60fps 61 帧 | 1.022s，1830 行，0 差异 |
| Linux 30fps 音频 | 182,280 字节，与 audio_30.pcm 逐字节相同 |
| Linux 60fps 音频 | 179,340 字节，与 audio_60.pcm 逐字节相同 |
| 安卓 30fps（qemu，静态版） | 1830 行，0 差异 |
| 安卓 60fps（qemu，静态版） | 1830 行，0 差异，1.028s |
| Windows 30fps（wine） | 1830 行，0 差异；waveOut 输出与 audio_30.pcm 前 239,904 字节相同 |
| Windows 60fps（wine） | waveOut 输出与 audio_60.pcm 前 119,952 字节相同 |

安卓的 AAudio 只验证到编译和动态链接（`NEEDED libaaudio.so`），出声要在真机上听。

## 数据格式

`data/frames.bin` 是 `BADP` v2：4 字节魔数、u16 版本、u16 宽、u16 高、u32 帧数，
之后每帧 2400 字节亮度索引。颜色不存，播放时用 7 个锚点整数插值出 256 级暖色表，
字符按亮度分 `# * . 空` 四档。

## 成片

各个版本都在 [成片归档](https://github.com/Caesar1486/badapple-terminal-player/releases/tag/v5)。

## 许可

代码 MIT。帧数据和音轨仅用于个人学习与演示，版权归原权利人。
