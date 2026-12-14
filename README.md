# Bad Apple!! 终端字符播放器

![终端运行截图](preview/frame4500.png)

一条命令，在终端里放完 3 分 39 秒的《Bad Apple!!》。
6572 帧按 80×30 逐帧采样，30 / 60 两档同长，带原曲音轨。Linux / Windows 按 8 级灰度铺开（` ` `.` `:` `-` `=` `+` `*` `#`），剪影边缘有两档中间调过渡；安卓版按终端行列排版，用星点勾轮廓、细纹填充，软键盘弹出或收起会自动重排。Linux / Windows 固定 80×30。

## English

**Bad Apple!! in a terminal: 6,572 frames at 80×30, 3:39, original audio, three platforms, one command each.**

A release is a ~13 MB archive holding the frame data, the audio track, and one binary per platform. Linux and Windows render eight shades of gray through ` .:-=+*#`; Android lays the picture out to the terminal grid and reflows when the soft keyboard opens. Nothing to install, no runtime to bootstrap.

The players are written in x86-64, aarch64 and win64 assembly — one file each, no libc, no C runtime. Linux issues raw syscalls and reaches ALSA through its shared library; Windows calls kernel32 and winmm; Android links only libaaudio. The Linux binary is under 18 KB. The rest of the repo — frame packing, frame verification, packaging — is assembly too, driving `curl`, `tar` and `sha256sum` where those tools do the job better than syscalls would.

The three platforms share one behavioral contract: same argument parsing, same exit codes, same error strings, same 14-byte `BADP` header check, same two lookup tables for glyphs and color anchors. `build/selftest` enforces it with assertions covering rendering, argument handling and SIGINT cleanup; run it before trusting a build. `docs/DECISIONS.md` records why the project is shaped this way, including why there are almost no comments.

[![Build Check](https://github.com/Caesar1486/badapple-terminal-player/actions/workflows/build.yml/badge.svg)](https://github.com/Caesar1486/badapple-terminal-player/actions/workflows/build.yml)
[![Release](https://img.shields.io/github/v/release/Caesar1486/badapple-terminal-player)](https://github.com/Caesar1486/badapple-terminal-player/releases)
![License](https://img.shields.io/badge/license-MIT-blue.svg)
![Platform](https://img.shields.io/badge/platform-linux%20%7C%20windows%20%7C%20android-lightgrey.svg)

## 一条命令

每个平台一条，先花几秒测四个通道、挑最快的那个下载，再解压启动。帧数据与音轨随包分发，约 13 MB。

**安卓 arm64（Termux）**

换源、补完中断的 dpkg 事务、缺什么装什么（只查 `curl` / `tar` / `gzip`，不整机升级）、测速、下载、解压、启动一条走完；清华不通就把开头那条 `echo` 换成北外镜像 `http://mirrors.bfsu.edu.cn/termux/apt/termux-main`。

```bash
echo "deb http://mirrors.tuna.tsinghua.edu.cn/termux/apt/termux-main stable main" > $PREFIX/etc/apt/sources.list; \
apt update; dpkg --configure -a; \
need=""; for p in curl tar gzip; do command -v $p >/dev/null 2>&1 && echo "✓ $p 已有" || need="$need $p"; done; \
[ -z "$need" ] || { echo "装:$need"; apt -y install $need && echo "✓ 依赖装好"; }; \
u="https://github.com/Caesar1486/badapple-terminal-player/releases/latest/download/badapple-android-arm64.tar.gz"; \
b=$(for m in "" "https://hk.gh-proxy.com/" "https://ghfast.top/" "https://gh-proxy.com/"; do echo "$(curl -L -o /dev/null -s -w '%{speed_download}' --max-time 5 -r 0-1048575 "${m}${u}")|${m}"; done | sort -rn | head -1 | cut -d'|' -f2); \
mkdir -p ~/badapple; cd ~/badapple; echo "通道: ${b:-直连}"; curl -# -fL -o ba.tar.gz "${b}${u}" && \
tar -xzf ba.tar.gz && rm -f ba.tar.gz && chmod +x badapple_arm64 badapple_arm64_static && ./badapple_arm64
```

**Linux x86_64**

```bash
u="https://github.com/Caesar1486/badapple-terminal-player/releases/latest/download/badapple-linux-x86_64.tar.gz"; b=$(for m in "" "https://hk.gh-proxy.com/" "https://ghfast.top/" "https://gh-proxy.com/"; do echo "$(curl -L -o /dev/null -s -w '%{speed_download}' --max-time 5 -r 0-1048575 "${m}${u}")|${m}"; done | sort -rn | head -1 | cut -d'|' -f2); mkdir -p ~/badapple && cd ~/badapple && echo "通道: ${b:-直连}" && curl -# -fL -o ba.tar.gz "${b}${u}" && tar -xzf ba.tar.gz && rm -f ba.tar.gz && chmod +x badapple_asm && ./badapple_asm
```

**Windows 10/11 x64（PowerShell）**

```powershell
$u="https://github.com/Caesar1486/badapple-terminal-player/releases/latest/download/badapple-windows-x64.zip"; $b=""; $bs=-1; foreach($m in @("","https://hk.gh-proxy.com/","https://ghfast.top/","https://gh-proxy.com/")){$s=[double]("0"+(curl.exe -L -o NUL -s -w "%{speed_download}" --max-time 5 -r 0-1048575 "$m$u")); if($s -gt $bs){$bs=$s;$b=$m}}; $d="$env:USERPROFILE\badapple"; mkdir $d -Force|Out-Null; cd $d; Write-Host "通道: $b"; curl.exe -# -fL -o ba.zip "$b$u"; Expand-Archive ba.zip -Force; Remove-Item ba.zip; .\badapple.exe
```

**Windows 10/11 x64（cmd，走固定镜像）**

cmd 不方便测速，固定用当前最快的 `hk.gh-proxy.com`；连不上就把前缀换成空或 `ghfast.top`。

```bat
cd /d "%USERPROFILE%" && mkdir badapple 2>nul & cd badapple && curl -# -fL -o b.zip https://hk.gh-proxy.com/https://github.com/Caesar1486/badapple-terminal-player/releases/latest/download/badapple-windows-x64.zip && tar -xf b.zip && del b.zip && badapple.exe
```

三个包在 Releases 的 `latest`：

```text
安卓   https://github.com/Caesar1486/badapple-terminal-player/releases/latest/download/badapple-android-arm64.tar.gz
Linux  https://github.com/Caesar1486/badapple-terminal-player/releases/latest/download/badapple-linux-x86_64.tar.gz
Win    https://github.com/Caesar1486/badapple-terminal-player/releases/latest/download/badapple-windows-x64.zip
```

**通道速度参考**

同一条命令连测两轮，同一通道能差七倍：

```text
                  第 1 轮      第 2 轮
直连 github.com   2291 KB/s   2416 KB/s
hk.gh-proxy.com    176 KB/s    281 KB/s
ghfast.top         139 KB/s    119 KB/s
gh-proxy.com       515 KB/s     69 KB/s
```

镜像随线路和时间波动，排不出稳定的第一名，所以四条命令都带测速，本机现测现选。测试机在机房网络，直连稳定在 2 MB/s；移动网络下直连通常更慢，镜像才有意义。

`ghproxy.net`、`ghproxy.cc`、`mirror.ghproxy.com`、`github.moeyy.xyz` 以及另一批十几条常见前缀（`gh-proxy.top`、`ghproxy.top`、`gh.llkk.cc`、`hub.gitmirror.com`、`gitdl.cn`、`slink.ltd` 等）不通：域名解析失败、返回 500，或返回的是网页不是文件。

**教室 / 机房离线跑（U 盘或共享盘）**

1. 拷**整个文件夹**：`badapple.exe`、`data\`（`frames.bin`）、`assets\`（`audio.pcm`）。只拷 exe 会报"打不开帧数据文件"。
2. 双击 `badapple.exe`，按 `1` 走 30 fps。程序启动时会把控制台设成 80×32 并切成 UTF-8，画面不滚动、中文不乱码。
3. 弹"Windows 已保护你的电脑"：点**更多信息** → **仍要运行**。这是没有代码签名的正常提示，程序只链 `kernel32` 和 `winmm`。
4. 若窗口被改小、被终端吃掉，或系统缩放是 125% / 150% 导致 80 列显示不全：右键标题栏 → 属性 → 布局，把窗口大小改成 80 列 × 32 行；`Alt+Enter` 切全屏，缩放调大的机器优先用全屏。
5. 没耳机就静音看：音轨打不开时程序照播不报错。

安卓和 Windows 无参数启动先出菜单：↑/↓ 选中，回车开始，也可以按 1 / 2 / 3；Linux 直接进播放。想跳过菜单：

```bash
./badapple_asm --fps 60
```

两档均为完整 3 分 39 秒，均带音轨。

## 环境要求

| 平台 | 系统 | 依赖 | 声音 | 终端 |
| --- | --- | --- | --- | --- |
| Linux x86_64 | glibc ≥ 2.17（CentOS 7 / Ubuntu 16.04 起） | `libasound2` | ALSA，直推 PCM | ≥ 80 列，UTF-8，24 位色 |
| 安卓 arm64 | Android 8.0+ 有声；更老的系统用 static 版看画面 | 无 | AAudio | 边缘星点 + 细纹填充，按终端尺寸铺满 |
| Windows x64 | Windows 10 1809+ / 11 | 无 | waveOut（winmm） | ≥ 80 列，支持 VT |

安卓每帧读终端行列：宽 79 列封顶，高按 4:3 比例算，屏幕够高就铺满（纵向最多拉 1.6 倍），列多时保持比例；Linux/Windows 固定 80×30，终端至少 80 列。

安卓包里有 `badapple_arm64_static`，没有 AAudio 的系统用它，只有画面。

macOS 没有对应二进制：源码直接调用 Linux 与 Windows 的系统接口，也编不过去。

## 音频输出

音轨提前用 ffmpeg 转成裸 PCM（s16le / 单声道 / 24000），整首 219 秒，两档共用：

- Linux：`snd_pcm_writei`，30fps 每帧 800 个采样，60fps 每帧 400 个
- Windows：`waveOutWrite`，整条音轨一次交给声卡
- 安卓：`AAudioStream_write`，24k 单声道展开成 48k 立体声，每帧一块

60fps 档在运行时把同一帧写两次，不另存一份数据：帧号取 `i >> 1`，音轨位置照常按每帧 400 采样推进，总时长不变。

## 命令行

```bash
./badapple_asm --fps 60                   # 直接播 60 帧
./badapple_asm --fps 0                    # 不限速，尽全力跑完（逐字比对用）
./badapple_asm --start 3000 --limit 300   # 从第 3000 帧放 300 帧
./badapple_asm --plain                    # 只出字符，不出颜色
./badapple_asm --no-audio                 # 静音
./badapple_asm --pcm 别的音轨.pcm          # 换音轨
./badapple_asm --device null              # 换 ALSA 设备
./badapple_asm --file 别的.bin            # 换帧文件
./badapple_asm --help                     # 参数一览
```

Windows 用环境变量：`BADAPPLE_FPS`、`BADAPPLE_START`、`BADAPPLE_LIMIT`、`BADAPPLE_PLAIN`、`BADAPPLE_FILE`、`BADAPPLE_PCM`。

`--start` 与 `--limit` 的单位跟档位走：30 档是源帧号（0–6571）；60 档是**虚拟帧号**（0–13143），一个源帧占两个号，`i` 与 `i+1` 都落到源帧 `i >> 1`。这套编号不对应任何真实帧：`frames.bin` 里没有第 7000 帧，只有第 3500 帧。`--file` 变了：不管哪个档位，帧文件一律按源帧解释，传 6572 帧的 `frames.bin`；若拿旧版那份 13144 帧的 60 帧数据文件顶进去，只有前一半会被用到。

`--fps`、`--start`、`--limit` 只收非负十进制整数：负数、字母、空串都报「参数值必须是非负十进制整数」并退出 1，不会悄悄当成 0。`--pcm`、`--device` 只要显式写了就按硬错误处理，文件或设备打不开立刻报错退出 1；不写则走默认路径，打不开就静音播下去。`--no-audio` 完全不碰音频，也不校验 `--pcm`。

Linux 与安卓彩色模式进入时隐藏光标（`ESC[?25l`），退出时恢复光标并复位属性（`ESC[?25h ESC[0m`），也都装了 SIGINT 处理器，按 Ctrl-C 会先写恢复序列再以 130 退出。Windows 不隐藏光标：每帧结束把光标定位到第 32 行第 1 列（`ESC[32;1H`，80×32 的控制台里这一行始终空着），Ctrl-C 之后光标停在那儿，看得见，也就不需要处理器收尾。`--plain` 只写字符和换行，不带任何转义序列。

安卓版只有 `--fps`、`--start`、`--limit`、`--plain`、`--file`、`--help`，音轨固定读 `assets/audio.pcm`，没有 `--pcm`、`--device`、`--no-audio`；Windows 版没有 `--device` 的对应物，`waveOutOpen` 失败仍静音继续。`BADAPPLE_PCM` 显式设成打不开的路径会报错退出 1，不设则用默认音轨。

## 从源码构建

需要 `as` 与 `ld`（binutils）；安卓另加 NDK，Windows 另加 binutils-mingw-w64。帧数据和音轨不入库，首次构建或自检发现缺素材时自动拉取（22 MB，校验 sha256 后解压），也可单独执行 `./build/batool fetch_assets`。

```bash
as --64 -o build/batool.o asm/batool/build_asm.S    # 引导构建入口，18 KB
ld -s -o build/batool build/batool.o

build/batool linux                    # Linux x86_64，链 libasound
build/batool windows                  # binutils-mingw-w64，MINGW_LIB 指向它的 lib
ANDROID_NDK=/path/to/ndk build/batool android         # 动态链接 libaaudio，有声
ANDROID_NDK=/path/to/ndk build/batool android-static  # 静态，无声，自检用
build/batool build_tools all          # 三平台帧工具；也可只造 linux / android / windows
build/batool package                  # 打三个发行包
```

## 工具分工

| 事情 | 入口 | 实现 |
| --- | --- | --- |
| 编译、打包、素材下载校验 | `build/batool` | 汇编，调度 `curl` / `tar` / `sha256sum` |
| 帧包与音轨生成 | `build/media` | C |
| 自检 | `build/selftest` | C，覆盖渲染、参数、信号三组 |

构建与打包在 `asm/batool`（汇编），帧包与自检在 `tools/*.c`（C），Windows 侧的 14 条运行时断言在 `tools/wincheck.cpp`（C++）。

## 重新生成帧数据

解码交给 ffmpeg，装成 `BADP` 由汇编工具完成。入口是 `build/media`（源码 `tools/media.c`）：

```bash
cc -O2 -o build/media tools/media.c
build/media make_frames badapple.mp4              # 视频 → data/frames.bin（80×30，6572 帧）
build/media extract_frames "frames/%04d.png"      # PNG 序列 → data/frames.bin
build/media make_pcm 30                           # assets/audio_30.mp3 → .pcm（24 kHz 单声道 s16le）
```

两条帧命令输出同一份 `data/frames.bin`，30 / 60 两档共用。

帧包与音轨生成用 C：`frames_pack` 先 `fstat` 再整块 `mmap`，只吃常规文件、接不了管道，`rawvideo` 必须先落临时文件，再叠加 ffmpeg 的进程编排与参数拼装，C 的代码量和出错面都更小。`asm/batool` 管参数拼装、路径拼接、退出码判定与结果比对，HTTP、解压、哈希交给 `curl`、`tar`、`sha256sum`。

工具本身按平台分开放：`asm/tools/*.S`（Linux x86_64，`as`+`ld`）、
`asm/tools/aarch64/*.S`（安卓 Termux，NDK clang）、`asm/tools/win64/*.S`（Windows x64，`as`+`ld`，调用 kernel32 API）。

```bash
build/batool build_tools linux      # 三个工具 → build/
build/batool build_tools android    # → build/tools/aarch64/（ANDROID_NDK_HOME 或 ANDROID_NDK）
build/batool build_tools windows    # → build/tools/win64/（需要 x86_64-w64-mingw32-ld）
build/batool build_tools all        # 三条一起
```

三个平台的两件套是同名的 `frames_pack`、`frames_check`，参数一致，输出也一致。

`frames_check <输出.txt> <帧文件> <起始帧> <帧数>` 逐字符比对播放器 `--plain` 文本与帧数据（行尾空格忽略），
不一致时打印出错位置：

```
FAIL frame=503 row=10 col=10 expect=' ' got='#'
FAIL frame=500 row=20 len exp=80 got=0
```

文件打不开、帧头不符、参数不足时输出对应提示，例如 `FAIL cannot open text file`、`FAIL frames header is not BADP`。

## 项目结构

```
asm/
  x86_64/badapple.S        Linux 播放器
  aarch64/badapple.S       安卓播放器
  win64/badapple.S         Windows 播放器
  tools/                   帧工具（Linux x86_64）
  tools/aarch64/           帧工具（安卓 aarch64）
  tools/win64/             帧工具（Windows x64，含公共入口 entry.inc）
tools/                      C / C++ 源码：媒体生成、自检、Windows 运行时校验
data/                      帧数据（不入库，batool fetch_assets 拉取）
assets/                    音轨与素材（同上）
docs/                      数据格式说明（BADP v2）
.github/workflows/         三平台 CI
```

## 自检

```bash
cc -O2 -o build/selftest tools/selftest.c && ./build/selftest
```

缺素材时全量自检会先跑 `batool fetch_assets`。只想确认工具链通不通，用 `./build/selftest --quick`：约十秒，跳过素材下载、全片播放和安卓 / Windows 构建，保留参数解析、错误路径、单帧渲染与 SIGINT。

Linux 用 `frames_check` 对照 30fps 的 61 帧，再验 60fps 输出确实是同段每帧写两遍；Linux 再验两档音频字节；安卓在 qemu 里跑同一套汇编工具（`frames_check` 正反两个用例），并跑静态版播放器的行数与行宽。

播放器回归覆盖：全片播完（197,160 行、exit 0）、`--limit` 越过末尾收在文件尾、截断帧文件被拦、非法 `--fps 45` 被拒、负 `--start` / 非数字 `--fps` / 负 `--limit` / 空 `--start` 报「参数值必须是非负十进制整数」、显式 `--pcm` 与 `--device` 缺失各报对应错误、`--no-audio` 时不校验 `--pcm`、彩色模式首尾的光标隐藏与恢复。安卓侧在 qemu 里另跑负 `--start`、非数字 `--fps`、光标隐藏三条。CI 的 linux job 直接运行 `build/selftest`。

## 实测记录

| 项目 | 结果 |
| --- | --- |
| Linux 30fps 61 帧 | 2.033s，1830 行，0 差异 |
| Linux 60fps 61 帧 | 1.016s，1830 行，0 差异 |
| 安卓 30fps（qemu，静态版） | 1830 行，行宽/字符集通过；80×24 与 80×48 两种终端重排后均不越界 |
| 安卓 60fps（qemu，静态版） | 1830 行，行宽/字符集通过 |
| Windows x64 两件套（Actions windows-latest） | `frames_pack` 回环逐字节一致；`frames_check` 正例 OK、负例 FAIL |
| Windows 播放器文本（同上） | `BADAPPLE_PLAIN=1` 输出 1830 行，sha256 与 Linux 版相同 |
| 自检脚本 | 跑 `./build/selftest` 看输出，断言数只增不减（本机带 NDK 与 qemu；无 mingw 链接器时跳过 Windows 播放器） |

## 数据格式

`data/frames.bin` 是自定义容器 `BADP` v2：14 字节头（magic、版本、宽、高、帧数），之后每帧 `宽×高` 字节亮度索引；颜色不存，Linux / Windows 用 7 个锚点插值，安卓按终端尺寸用星点与细纹填充。

完整字段表、不变量、参考文件哈希和校验命令见 [docs/BADP.md](docs/BADP.md)。

## 工具约定

`frames_pack`、`frames_check` 三平台同名同参，便于脚本直接复用：

| 工具 | 参数 | 成功 | 失败 |
| --- | --- | --- | --- |
| `frames_pack` | `<裸灰度> <输出> <宽> <高> <帧数>` | 退出 0，无输出 | 退出非 0 |
| `frames_check` | `<输出.txt> <帧文件> <起始帧> <帧数>` | 打印 `OK`，退出 0 | 打印 `FAIL frame=… row=… col=… expect=… got=…`，退出 1 |

输入输出缓冲按文件实际大小申请：Linux / aarch64 用 `fstat` + `mmap`，Windows 用 `GetFileSizeEx` + `VirtualAlloc`。

三个平台的播放器共用同一套输入校验：帧长度必须等于 `14 + 宽×高×帧数`；`--fps` 只接受 30 / 60 / 0；`--fps` / `--start` / `--limit` 的值必须是纯十进制数字，负号、字母、空串一律报「参数值必须是非负十进制整数」退出 1；`--start` 等于或超出总帧数报错退出。输出缓冲上限 262,144 字节，Linux 与 Windows 在加载后按 `宽×高×20` 检查；安卓按终端重排，网格上限 79×96，单帧最多 151,680 字节，天然落在缓冲内。

`frames_check` 的行宽不符会打印 `FAIL frame=500 row=20 len exp=80 got=0`；文件打不开、帧头不是 `BADP`、参数不足各有独立提示。

## 成片

各个版本都在 [成片归档](https://github.com/Caesar1486/badapple-terminal-player/releases/tag/v5)。

## 许可

代码 MIT。帧数据和音轨版权归原权利人。

