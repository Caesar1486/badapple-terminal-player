# Bad Apple!! · 终端字符动画播放器

> 用字符把《Bad Apple!!》逐帧拼成画，在终端里按帧率动态播放。
> C++17 实现，**零第三方图像库依赖**；帧数据离线生成，播放器只负责读取与渲染，手机即可编译运行。

![License](https://img.shields.io/badge/license-MIT-blue.svg)
![Language](https://img.shields.io/badge/C%2B%2B-17-orange.svg)
![Build Check](https://github.com/Caesar1486/badapple-terminal-player/actions/workflows/build.yml/badge.svg)

## 预览

| 第 150 帧 | 第 500 帧 | 第 900 帧 | 第 2700 帧 |
| --- | --- | --- | --- |
| ![frame150](preview/frame150.png) | ![frame500](preview/frame500.png) | ![frame900](preview/frame900.png) | ![frame2700](preview/frame2700.png) |

## ✨ 特性

- **伪彩色上色**：按亮度查内置 256 级暖调 LUT，暗部深红棕、亮部暖白；四档强阈值分级，剪影层次清晰。
- **帧率对齐**：基于 `steady_clock` 对齐时间轴 `sleep_until`，帧间漂移自动补偿、不累积；支持最高 240fps。
- **音画同步**：内置主题音效后台起播，与画面同一时间轴对齐；按平台探测后端（Termux 用 `mpv` 的 OpenSL ES，桌面用 `aplay`/`ffplay`），缺失时静默降级。
- **零图像依赖**：字符分级映射，不链接 OpenCV / SDL 等重型库，编译产物小、易移植。
- **健壮校验**：魔数 / 版本 / 宽高 / 帧数 / 帧字节完整性逐项校验；缺文件、损坏、越界、非法参数均非零退出。
- **自动缩放**：终端不小于源帧时按 1:1 居中、不拉大放虚；不足时等比缩小，按重叠面积加权聚合亮度平滑映射，窄屏小窗自适应，不变形、不换行堆叠。
- **优雅退出**：RAII 光标守卫 + `SIGINT/SIGTERM` 信号处理，中断后终端光标一定恢复。
- **双构建形态**：模块化多文件版；另附合并单文件版，可直接贴入图形化 IDE 编译。

## 🧰 运行环境与依赖

**播放器（C++）**
- 编译器：支持 C++17 的 g++ / clang++；后台音频用 `fork/exec/kill` 实现，依赖 POSIX API 与线程，仅支持 POSIX 系统（Linux、macOS、Android Termux）。
- 第三方图像库：无。
- 音频后端（可选）：Android/Termux 需要 `mpv`（走 OpenSL ES，`aplay` 在那里打不开声卡）；桌面用 `aplay`（alsa-utils）或 `ffplay`（ffmpeg）。均缺失时画面照常、静音降级。

**生成器（Python 工具，仅生成帧数据时需要）**
- 运行时：Python 3.8+；第三方库 `Pillow`、`numpy`；外部命令 `ffmpeg`。
- 安装依赖：`pip install Pillow numpy`。

## 🚀 快速开始

### 方式一：Termux 一条命令（推荐，不留仓库副本）

```bash
d="${TMPDIR:-$PREFIX/tmp}/ba-src"; rm -rf "$d"; mkdir -p "$d" && curl -fsSL https://codeload.github.com/Caesar1486/badapple-terminal-player/tar.gz/refs/heads/master | tar -xz -C "$d" --strip-components=1 && cd "$d" && bash install.sh --fps 60 --loop; cd ~; rm -rf "$d"
```

脚本依次完成：装 clang / curl / unzip / mpv → 拉素材（断点续传，断线自动重试）→ 编译 → 装到 `~/badapple` → 直接开播。播放参数照常追加，如 `--fps 60`、`--loop`、`--no-audio`。

### 方式二：已经装过，再放一遍

```bash
cd ~/badapple && ./badapple --fps 60
```

程序和素材都在 `~/badapple`，不用重新下载或编译。

### 方式三：留一份源码在本地

```bash
pkg install git -y
git clone https://github.com/Caesar1486/badapple-terminal-player.git
cd badapple-terminal-player
bash install.sh
```

以上三种方式用的是同一个入口脚本 `install.sh`：环境检测、依赖安装、素材获取、编译、安装、启动全在里面，没有第二个脚本。

素材包（`data/frames.bin`、`assets/audio.wav`）在本仓库 Release：<https://github.com/Caesar1486/badapple-terminal-player/releases/tag/v1>，脚本默认自动下载，也可由本地离线包或[素材生成](#-素材生成)步骤放入。

### 图形化 IDE（如 Cxxdroid）

1. 新建 C++ 工程，把 `src/single-file/main_all.cpp` 全部内容粘贴进去（已合并全部头文件）。
2. 自备 `data/frames.bin` 放到工程工作目录；路径不同时用 `--data <路径>` 指定。
3. 点编译运行；流畅度可加 `--fps 60`。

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

> Termux 内通常用自带 clang 直接编译；NDK 交叉编译用于在非安卓机器上验证可移植性与产出各架构二进制。

### 手机 C++ IDE（如 Cxxdroid）

直接把 `src/single-file/main_all.cpp` 全部内容贴进工程，点编译运行即可；无需额外头文件。

## 📟 命令行参数

| 参数 | 作用 |
| --- | --- |
| `./badapple` | 全片播放，默认 30fps |
| `--fps 60` | 指定帧率（1–240） |
| `--loop` | 循环播放 |
| `--limit N` | 只播放前 N 帧（测试用） |
| `--dump 150` | 打印第 150 帧字符画后退出 |
| `--info` | 查看帧数与画面尺寸 |
| `--no-audio` | 关闭内置音频，只播画面 |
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

# 2. 抽取音轨 → 44100Hz 立体声 PCM WAV（不二次压损，与画面对齐）
ffmpeg -i badapple.mp4 -ac 2 -ar 44100 -c:a pcm_s16le assets/audio.wav

# 3.（可选）导出某一帧的字符画预览（读 data/frames.bin）
python3 tools/export_preview.py --data data/frames.bin --frame 150 --out preview/frame150.png
```

## ❓ 常见问题

- **画面滚动堆叠、出现乱码**：当前终端不支持 ANSI 转义序列，换用支持真彩色的终端（Termux、Windows Terminal、iTerm2 等），并建议横屏。
- **听不到声音**：Termux 里的 `aplay` 打不开声卡，需要 `mpv`：`pkg install mpv`，随后直接运行即可（自动使用 `--ao=opensles`）。Debian/Ubuntu 装 `alsa-utils` 即可。临时可加 `--no-audio` 只看画面。
- **提示「不支持的数据版本」**：帧数据是旧格式，用 `tools/extract_frames.py` 重新生成 v2。
- **颜色偏灰、不上色**：终端不支持真彩色，加 `--color 256` 切灰阶兼容模式。

## 📝 自测记录

- 编译器：g++ 11.4，多文件版与单文件版均以 `-std=c++17 -O2 -Wall -Wextra -Wpedantic` 编译零警告；CMake Release 构建通过；单元测试 35 项全过。
- 帧率实测（每档 30 帧）：30fps 1.03s；60fps 0.52s；120fps 0.27s。
- 四架构 NDK 交叉编译：aarch64 / armv7a / i686 / x86_64 多文件版与单文件版均零警告，动态依赖仅 Bionic `libc/libm/libdl`，`libstdc++` 静态链接。
- 渲染基准（x86 主机 g++ -O2，纯字符拼接、不含节拍等待与终端输出，`tools/bench_render.cpp`）：1:1 真彩色约 140 μs/帧（等效 ~7k fps）；60×20 窄网格约 75 μs/帧；1:1 256 色约 81 μs/帧。手机实际帧率受终端刷新与字符输出 IO 制约，该数字不代表真机实测帧率。
- 异常分支：缺文件、魔数不符、版本不符、帧头截断、帧号越界、未知参数、非法/越界 fps、音频文件缺失均按约定报错非零退出，不裸抛异常。
- CI：`.github/workflows/build.yml` 在 gcc/clang 下分别编译多文件版与单文件版；CI 只做编译检查，不运行播放（仓库不含素材）。

### 已知限制

- 云端主机无音频声卡，出声效果需在带扬声器的终端环境确认；音轨解码与音频进程拉起已验证。
- 云端容器未暴露 KVM 虚拟化，安卓侧仅完成 NDK 四架构交叉编译与链接校验（零警告通过）；各架构二进制在真机/模拟器上的实际运行、终端配色与换行仍需在安卓设备上确认。
- 源帧为 80×30；终端不小于源帧时逐格 1:1 输出，缩小按面积加权聚合，极端小窗口下聚合仍会合并部分单格细节。
- `--color 256` 为灰阶近似；真彩色效果依赖终端支持 24 位色。
