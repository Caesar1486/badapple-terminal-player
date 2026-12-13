# Bad Apple!! · 终端字符动画播放器

> 用字符把《Bad Apple!!》逐帧拼成画，在终端里按帧率动态播放，带原曲音轨。
> C++17 实现，零第三方图像库，手机（Termux）上一条命令装完直接播。

![License](https://img.shields.io/badge/license-MIT-blue.svg)
![Language](https://img.shields.io/badge/C%2B%2B-17-orange.svg)
![Build Check](https://github.com/Caesar1486/badapple-terminal-player/actions/workflows/build.yml/badge.svg)

## 技术栈

| 类别 | 内容 |
| --- | --- |
| 运行环境 | Android 13 Termux（免 Root）、Linux x86_64；macOS / WSL 可构建 |
| 主程序语言 | C++17，g++ 11.4 / clang 编译；安卓用 NDK r26d clang 交叉编译 aarch64 / armv7a / i686 / x86_64 |
| 素材工具链 | Python 3.12（Pillow、numpy）+ ffmpeg |
| 实验性底层原型 | x86_64 NASM 汇编、aarch64 GAS 汇编 |
| 媒体格式 | MP3，44.1kHz 立体声；成片 h264 + aac，1920×1080，30fps |
| 第三方依赖 | 不依赖图像库；音频后端按平台探测 mpv / ffplay / aplay，无后端时画面照常、静音播放 |

## 预览

| 第 150 帧 | 第 1500 帧 | 第 3500 帧 | 第 6000 帧 |
| --- | --- | --- | --- |
| ![frame150](preview/frame150.png) | ![frame1500](preview/frame1500.png) | ![frame3500](preview/frame3500.png) | ![frame6000](preview/frame6000.png) |

## ✨ 特性

- **伪彩色上色**：按亮度查内置 256 级暖调 LUT，暗部深红棕、亮部暖白；四档强阈值分级，剪影层次清晰。
- **帧率对齐**：基于 `steady_clock` 对齐时间轴 `sleep_until`，帧间漂移自动补偿、不累积；提供 30 / 60 fps 两档。
- **音画同步**：30 / 60 帧各配一条专用音轨，按帧率自动选用；两条音轨时长已与档位对齐，不再变速。后端按平台探测（Termux 用 `mpv` 的 OpenSL ES，桌面用 `aplay`/`ffplay`）。
- **零图像依赖**：字符分级映射，不用第三方图像库。
- **健壮校验**：魔数 / 版本 / 宽高 / 帧数 / 帧字节完整性逐项校验。
- **增量重绘**：每帧只输出真正变化的格子，颜色没变就不重复下发；输出量比整屏重绘少约五分之四，帧率越高越省。
- **起播对齐**：经 mpv 的 IPC 查到音轨真的出声了才起画面，开头不会出现画面先跑、音乐后追。
- **自动缩放**：终端不小于源帧时按 1:1 居中、不拉大放虚；不足时等比缩小，按重叠面积加权聚合亮度平滑映射，窄屏小窗自适应，不变形、不换行堆叠。
- **启动选择**：不带参数启动时先列 30 / 60 两档（原速、2 倍速，附时长），方向键或数字选择，回车开播，音轨按选择自动切换。
- **结尾致谢**：播完一遍清屏后显示致谢（感谢、导演/编剧/主演/剪辑/配乐/后期署名、仓库地址），停留 5 秒；内容可用 `--outro` 改写，`--no-outro` 关闭。
- **优雅退出**：RAII 光标守卫 + `SIGINT/SIGTERM` 信号处理，中断后光标自动恢复。
- **双构建形态**：模块化多文件版；另附合并单文件版，可直接贴入图形化 IDE 编译。

## 🧰 环境要求

**播放器**

| 项 | 要求 |
| --- | --- |
| 系统 | Linux、macOS、Android（Termux）；Windows 走 WSL |
| 编译器 | 支持 C++17 的 g++ 或 clang++（脚本自动安装） |
| 终端 | 支持 ANSI 真彩色；手机建议横屏 |
| 磁盘 | 约 22MB（程序 + 帧数据 + 两条音轨） |
| 手机 | Android 7 及以上，免 Root |
| 素材 | 不用自己准备，脚本自动下载约 21MB |

**可选**

- 音频后端：Termux 用 `mpv`（脚本自动安装）；桌面用 `aplay` 或 `ffplay`。都没有时画面照常、静音播放。
- 生成器：只有自己重做帧数据才需要 —— Python 3.8+、`Pillow`、`numpy`、`ffmpeg`，装依赖 `pip install Pillow numpy`。

## 🚀 开箱即用

一条命令搞定：装编译器与音频后端 → 下载素材 → 编译 → 装到 `~/badapple` → 直接开播。中途不用输任何东西。

### 方式一：Termux 一条命令（推荐，不留仓库副本）

```bash
d="${TMPDIR:-$PREFIX/tmp}/ba-src"; rm -rf "$d"; mkdir -p "$d" && curl -fsSL https://codeload.github.com/Caesar1486/badapple-terminal-player/tar.gz/refs/heads/master | tar -xz -C "$d" --strip-components=1 && cd "$d" && bash install.sh; cd ~; rm -rf "$d"
```

启动后先在终端里选帧率，选好直接开播；播一遍显示致谢就结束，想循环加 `--loop`。素材下载支持断点续传，网络断了重跑同一条命令会接着下。

### 方式二：已经装过，再放一遍

```bash
cd ~/badapple && ./badapple
```

程序和素材都在 `~/badapple`，不用重新下载、也不用重新编译。

### 方式三：想把源码留在本地

```bash
pkg install git -y
git clone https://github.com/Caesar1486/badapple-terminal-player.git
cd badapple-terminal-player
bash install.sh
```

三种方式用的是同一个入口 `install.sh`，环境检测、依赖安装、素材获取、编译、安装、启动全在里面。

### 方式四：免编译运行包（网络慢或不想编译）

包里是编好的 arm64 程序、帧数据和两条音轨，不用装编译器，只需要 `unzip` 和 `mpv`。

```bash
pkg install -y unzip mpv
cd ~
curl -fL -C - -o badapple.zip "https://gh-proxy.org/https://github.com/Caesar1486/badapple-terminal-player/releases/download/v3/badapple-arm64.zip"
unzip -o badapple.zip -d badapple-run
cd badapple-run/badapple && bash run.sh
```
不带参数启动会列出 30 / 60 两档，方向键选择回车开播；也可 `bash run.sh --fps 60` 直接指定。

直链下载不动时，`install.sh` 会自动依次走 gh-proxy.org、gh-proxy.com、ghfast.top、api.gitproxy.dev 四个镜像；源码包同样可以把地址前面加上 `https://gh-proxy.org/` 前缀。

### 图形化 IDE（如 Cxxdroid）

1. 新建 C++ 工程，把 `src/single-file/main_all.cpp` 全部内容粘贴进去。
2. 自备 `data/frames.bin` 放到工程工作目录；路径不同时用 `--data <路径>` 指定。
3. 点编译运行即可。30 / 60 帧各配一条专用同步音轨，音画同时开始同时结束。

## 🛠 构建

### Linux / macOS（g++ 或 clang++）

```bash
g++ -std=c++17 -O2 -Wall -Wextra -Wpedantic src/main.cpp -o badapple
# 或 clang++ -std=c++17 -O2 -Wall -Wextra -Wpedantic src/main.cpp -o badapple
```

### Windows

后台音频依赖 `fork/exec/kill` 等 POSIX 接口，**原生 Windows（MinGW/MSVC）无法直接编译**；请在 WSL 或 MSYS2 的 POSIX 环境内按上方 Linux 命令构建。

### 使用 CMake

```bash
cmake -S . -B build
cmake --build build -j
./build/badapple
```

### Android（NDK 交叉编译，四架构）

用 Android NDK r26d 的 clang 交叉编译出安卓可执行文件，产物为 PIE ELF，仅依赖 Bionic `libc/libm/libdl`，`libstdc++` 静态链接：

```bash
# 全部架构: aarch64 / armv7a / i686 / x86_64
NDK=/path/to/android-ndk-r26d bash tools/build_android.sh
# 只编单一架构，例如 x86_64
NDK=/path/to/android-ndk-r26d bash tools/build_android.sh x86_64
# 产物: build/<arch>/badapple（多文件版）、badapple-single（单文件版）
```

## 📟 命令行参数

| 参数 | 作用 |
| --- | --- |
| `./badapple` | 启动后选 30 / 60 帧，音轨自动跟着换 |
| `--fps 30 / 60` | 直接指定帧率，跳过选择菜单。两档各有专属同步音轨 |
| `--loop` | 循环播放 |
| `--limit N` | 只播放前 N 帧（测试用） |
| `--dump 150` | 打印第 150 帧字符画后退出 |
| `--info` | 查看帧数与画面尺寸 |
| `--no-audio` | 关闭内置音频，只播画面 |
| `--no-sync` | 不等音轨起播，画面立刻开始 |
| `--outro 文本` | 自定义结尾致谢，`\n` 表示换行 |
| `--no-outro` | 播完不显示致谢画面 |
| `--audio 路径` | 指定其他音频文件 |
| `--color true` | 真彩色（默认）；`--color 256` 切 256 色灰度兼容模式 |
| `--data 路径` | 指定帧数据文件 |
| `--help` | 帮助 |

## 📁 目录结构

```
badapple-terminal-player/
├── src/                        # C++17 源码（模块化分层，header-only 组件）
│   ├── main.cpp                # 入口：参数组装与模式分发
│   ├── config.hpp             # 默认路径、参数边界与退出码（集中配置）
│   ├── args.hpp               # 命令行解析与校验
│   ├── movie.hpp              # 帧数据加载与完整性校验
│   ├── renderer.hpp            # 伪彩色 LUT、字符分级、ANSI 拼接
│   ├── player.hpp              # 节拍器、播放循环、RAII 光标、信号处理
│   ├── audio.hpp               # 后台音频播放（后端探测 + 静默降级）
│   └── single-file/main_all.cpp# 合并单文件版，供图形化 IDE 直接粘贴编译
├── tools/
│   ├── extract_frames.py       # 帧生成器：视频 / PNG 序列 → 二进制帧数据
│   ├── export_preview.py       # 单帧字符画 PNG 导出
│   ├── build_android.sh        # NDK 四架构交叉编译脚本
│   └── bench_render.cpp         # 纯渲染耗时基准（主机编译运行）
├── preview/                    # 字符画静态预览
├── docs/                       # 设计与笔记
├── CMakeLists.txt              # CMake 构建
├── CONTRIBUTING.md             # 贡献规范
├── .github/workflows/          # GitHub Actions 编译检查
├── .gitattributes              # 换行符与二进制识别
└── README.md
```

## 🗃 帧数据格式（小端，`BADP` v2）

```
magic    4 字节  "BADP"
u16      版本 = 2
u16      宽
u16      高
u32      帧数
像素流   每像素 1 字节 = 亮度 0..255（0 最暗 / 255 最亮），行优先
```

- **伪彩色**：源片为纯黑白，播放器按亮度查内置 256 级暖调 LUT（暗→深红棕，亮→暖白）上色。
- **字符分级**：亮度四档强阈值 `#` / `*` / `.` / 空格，暗部实心、亮部留白，剪影干净。
- **颜色输出**：默认真彩色 `\033[38;2;r;g;b`；`--color 256` 切灰阶兼容模式。

## 🧩 设计细节

- **节拍器防漂移**：`steady_clock` 记录起点，`sleep_until(start + 间隔*(i+1))` 对齐时间轴，帧间误差不累积。
- **整帧缓冲输出**：一帧字符拼进单个 `std::string`，单次 `write` 输出，减少系统调用。
- **资源复用**：像素缓冲与帧缓冲跨帧复用，避免反复分配。
- **RAII 光标守卫**：进入隐藏光标；离开（含异常路径）一定恢复。
- **后端探测降级**：音频后端不可用时不阻断画面播放，仅静默。

## 🎞 素材生成

> 自备源片，用以下工具生成帧数据与音轨。

依赖：`ffmpeg`、Python 3、`Pillow`、`numpy`。

```bash
# 1. 视频 / PNG 帧序列 → 二进制帧数据
python3 tools/extract_frames.py --src badapple.mp4 --out data/frames.bin

# 2. 生成各档音轨（MP3，体积小；桌面要用 aplay 时可另存一份 WAV）
ffmpeg -i badapple.mp4 -ac 2 -c:a libmp3lame -b:a 160k assets/audio_30.mp3
# 需要 WAV 时：ffmpeg -i badapple.mp4 -ac 2 -ar 44100 -c:a pcm_s16le assets/audio.wav

# 3.（可选）导出某一帧的字符画预览（读 data/frames.bin）
python3 tools/export_preview.py --data data/frames.bin --frame 150 --out preview/frame150.png

# 4.（可选）给 60 帧生成一条 2 倍速同步音轨
ffmpeg -y -i assets/audio_30.mp3 -filter:a "asetrate=44100*2,aresample=44100" -ac 2 -c:a libmp3lame -b:a 160k assets/audio_60.mp3
```

## ❓ 常见问题

- **画面滚动堆叠、出现乱码**：当前终端不支持 ANSI 转义序列，换用支持真彩色的终端（Termux、Windows Terminal、iTerm2 等），并建议横屏。
- **听不到声音**：Termux 里的 `aplay` 打不开声卡，需要 `mpv`：`pkg install mpv`，随后直接运行即可（自动使用 `--ao=opensles`）。桌面端 mp3 音轨走 `ffplay`/`mpv`；`aplay` 只认 WAV。
- **提示「不支持的数据版本」**：帧数据是旧格式，用 `tools/extract_frames.py` 重新生成 v2。
- **颜色偏灰、不上色**：终端不支持真彩色，加 `--color 256` 切灰阶兼容模式。

## 📝 自测记录

- g++ 11.4 与 clang 下多文件版、单文件版以 `-Wall -Wextra -Wpedantic` 编译通过，单元测试 35 项全过。
- NDK r26d 交叉编译 aarch64 / armv7a / i686 / x86_64，产物仅依赖 Bionic `libc/libm/libdl`。
- 渲染基准（`tools/bench_render.cpp`）：1:1 真彩色约 140 μs/帧。

### 已知限制

- 原生 Windows（MinGW/MSVC）缺 `fork/exec`，需在 WSL 或 MSYS2 下构建。
- `--color 256` 为灰阶近似，真彩色效果依赖终端支持 24 位色。
