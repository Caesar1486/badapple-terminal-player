# Changelog

本项目遵循 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/) 规范，
版本号遵循 [Semantic Versioning](https://semver.org/lang/zh-CN/)。

## [0.5.4] - 2026-12-15

### Added
- `docs/BEHAVIOR.md`：十二条必须一致的行为，每条挂一句能在 `selftest.c` 里唯一命中的断言。`docs` job 逐行核对，命中 0 次或 2 次都红；`— 未覆盖` 的行数只许减少，不许顺手新增。作用是让"漏测"从记忆力问题变成红绿灯：删一条断言，这里立刻不平。
- `docs` job 增加两平台字符表比对：x86_64 与 win64 的 8 档字符必须逐字相同。改了档位却漏改另一份，输出会静默岔开，帧数行数全都对得上。
- `linux` job 增加跨平台输出比对：同一组参数（`--plain --no-audio --fps 30 --start 500 --limit 61`）分别跑 Linux 版与 wine 下的 Windows 版，`cmp` 必须一致。本地基准 148,230 字节，md5 `d5536432f348b0eb71ac7009ba11be26`。

## [0.5.3] - 2026-12-15

### Fixed
- 安卓版无参数启动黑屏。写 stdout 的那个包装函数用 `bl` 调写循环，把 x30 覆盖成自己的返回点，`ret` 之后回到自身的 `ret`，进程停在一条指令上。qemu 里能复现：只写出 7 字节清屏，之后没有任何系统调用。改成 `b` 尾调用。x86 与 win64 靠调用栈返回，不受影响。
- 自检新增一条：qemu 里无参数进菜单，确认标题和两档都出现在输出里。之前只测 `--plain` 播放，菜单从来没被覆盖过，所以这个 bug 一路走到用户手上。

## [0.5.2] - 2026-12-14

### Added
- `selftest --quick`：约十秒，跳过素材下载、全片播放与安卓 / Windows 构建，保留参数解析、错误路径、单帧渲染与 SIGINT。目的是让人克隆后五分钟内知道工具链缺什么，而不是等三分钟才发现没有 NDK。
- `docs/DECISIONS.md`：十条为什么——用汇编、几乎不写注释、三平台各写一份、自定义 `BADP` 头、60 档不存第二份、直推 ALSA、`batool` 去调 curl、两套渲染、什么情况该推翻以上。
- README 顶部英文说明，三平台、构建、行为契约一段说完。

### Changed
- `--quick` 与全量的分工写进 CONTRIBUTING：日常跑 `--quick`，提交前跑全量。

## [0.5.1] - 2026-12-14

### Changed
- Windows 不再隐藏光标。隐藏了就得有人恢复，而 Windows 没有控制台事件处理器，Ctrl-C 后光标会留在隐藏状态。改成不制造这个状态：每帧结束写 `ESC[32;1H`，把光标放到第 32 行第 1 列，80×32 的控制台里这一行始终空着，按 Ctrl-C 后光标停在那里，看得见。
- 退出恢复序列从 `ESC[?25h ESC[0m` 缩成 `ESC[0m`，因为没隐藏过。`--plain` 不写定位序列，转义数仍为零。
- `wincheck` 三条断言跟着改：输出不含 `ESC[?25l`、含 `ESC[32;1H`、结尾是 `ESC[0m`。

### Documented
- README 写明 `--start` / `--limit` 的单位：30 档是源帧号（0–6571），60 档是 60fps 帧号（0–13143），与拆掉 `frames60.bin` 之前一致。
- README 写明 `--file` 的语义变化：帧文件一律按源帧解释，旧的 13144 帧 `frames60.bin` 只剩前一半会被用到。
- README 的下载链接从 v20 补到 v22（发 v21 时漏改，链接停留了两个版本）。

## [0.5.0] - 2026-12-14

### Removed
- `data/frames60.bin` 这个概念。它原本是 `frames.bin` 每帧复制一遍的 31,545,614 字节副本，只为让 60fps 档有独立帧数。现在播放器读同一份 `frames.bin`，帧号取 `i >> 1`，每帧写两次，音轨每帧 400 采样，总时长与画面完全不变。
- 三平台的 `frames60` 工具（`asm/tools/frames60.S`、`aarch64/`、`win64/` 各一份，约 400 行汇编），以及 `media.c` 里的生成步骤、`batool` 里的编译与打包拷贝。

### Fixed
- `rmtree` 用 `unlink` 删子目录，必然返回 EISDIR，`dist_tmp` 里的旧文件清不掉。表现是改完打包逻辑后重打，包里仍然带着上一轮的 `frames60.bin`。改成 `rm -rf` 后，塞一个 `stale.bin` 进去再打包，确认被清除。

### Changed
- `batool` 的素材检查从三件（帧、60 帧、音轨）变两件；包内说明同步。
- 自检 46 → 44 条：删掉「frames60 生成」「aarch64 frames60 逐字节一致」两条，新增「画面 60fps 每帧双写等价」——按帧长切块逐字节比对 60fps 输出与 30fps 同段，确认偶数块与奇数块都等于 30fps 的同帧。
- 发行包 16.2 MB → 13.1 MB。

## [0.4.1] - 2026-12-14

只改文档与 CI，二进制与 `v20` 相同，未重新发版。

### Fixed
- `windows-命令.txt` 还指向 `v19`，会拉到缺信号收尾的旧包。改到 `v20`。
- README 两处写着“43 条断言”“PASS 43 / SKIP 1”，0.4.0 加到 46 条后失效。数字本身没有断言保护，越写越旧，直接删掉：表格只列覆盖范围，验收处写“跑 `./build/selftest` 看输出，断言数只增不减”。
- `actions/checkout` 被静默回退：`2dcaaa6` 已升到 `@v5` 消除 Node 20 弃用提示，`c921f65`（播放器改纯汇编那次全量重写）把它改回 `@v4`，没有任何记录。四处改回 `@v5`。
- README 的 Ctrl-C 承诺与实现不符：原文写三平台都“不会留下错位画面”，实际只有 Linux 与安卓装了 SIGINT 处理器，Windows 没有。改为按平台分述，写明 Windows 侧光标会留在隐藏状态。

### Removed
- `make_card.py`（97 行 Python）。它生成的是机房操作卡 PDF，那个产物已被否决，脚本没有任何引用；留着也与“仓库代码只用汇编、C、C++”这条规矩冲突。删除后仓库根目录不再有其他语言。

### Changed
- README 与工具分工表把 batool 的能力写准：它调度 `curl` / `tar` / `sha256sum`，不自实现 HTTP、解压与哈希。原措辞“不依赖外部进程”“只用系统调用”会让读者以为这些是自己写的。

## [0.4.0] - 2026-12-14

### Fixed
- 播放中途 Ctrl-C 留下隐藏光标：x86_64 与 aarch64 装 SIGINT 处理器，非 `--plain` 时先写 `ESC[?25h ESC[0m` 再以 130 退出，`--plain` 不写任何转义。此前没有任何信号处理，README 里“中断播放不会留下错位画面”的承诺没有兑现手段。
- 写输出不检查返回值：单次 `write` 改成循环写满并重试 EINTR，管道与慢终端下不再截断。Linux 实测 SIGINT 退出码 130、正常 0、plain 零转义；aarch64 在 qemu 下光标恢复生效，退出码受仿真层影响未能确认。

### Changed
- `docs/BADP.md` 按实现重写：字符档位由“高 2 位、四档”更正为 `v >> 5`、八档 ` .:-=+*#`，颜色锚点写明 7 个具体值；两条指向已删 shell 脚本的命令换成 `build/frames60`、`build/frames_check`。
- `CONTRIBUTING.md` 换成三条可判定门槛：自检 PASS 数不得减少、帧与音轨 sha256 对齐参考表、提交信息写明数据流落点与体积变化。

### Added
- 自检新增「信号与短写」一组三条断言，总数 43 → 46。
- 发行版 `v20`：Linux 17,664 B 不变，安卓动态 10,616 → 10,680 B、静态 8,088 → 8,216 B，Windows exe 未变。

## [0.3.9] - 2026-12-14

### Changed
- 仓库去掉全部 shell 脚本（9 个 `.sh`，568 行），构建、打包、素材下载与校验改由 `asm/batool`（汇编，18 KB）承担；帧包与音轨生成改由 `tools/media.c`，自检改由 `tools/selftest.c`（43 条断言），Windows 运行时断言由 `tools/wincheck.cpp`（14 条）承接。仓库只保留汇编、C、C++ 三种语言。
- `selftest.c` 的整文件文本查找改为 1 MB 环形窗口流式匹配，15 MB 全片输出不再只读前 1 MB；行数统计从逐字符改为 64 KB 块扫描。
- CI 三个平台 job 先用 `as` + `ld` 引导 `batool` 再调用；Windows job 改用 MSYS2 自带的 `ld` 交叉链接。

### Added
- Windows 播放器启动时把控制台切到 UTF-8 并设为 80×32（`SetConsoleOutputCP` 与两步 `SetConsoleWindowInfo`、`SetConsoleScreenBufferSize`），画面不再因默认 25 行滚动；每步允许失败，输出重定向到文件或管道时自动跳过。
- 包内 `说明.txt` 重写为机房步骤并加 UTF-8 BOM，Win10 记事本直接可读。
- README 增加教室 / 机房离线五步：整目录拷贝、SmartScreen 放行、窗口改 80×32、无耳机静音照播。
- README 的四条安装命令改为自带测速：花 5 秒量直连与三个镜像前缀，挑最快的下载；进度条取代静默模式。附两轮实测对照，四个通道最大差七倍。
- 发行版 `v19`：三个平台的包重打，Windows exe 由 Actions 产出后并入。

### Fixed
- README 安卓一条命令下载的是 `badapple-linux-x86_64.tar.gz`，随后对 `badapple_arm64` 赋权必然失败；改为 `badapple-android-arm64.tar.gz`，并对两个二进制一起赋权。
- 安卓包内说明列了播放器并不支持的 `--no-audio`，照抄会得到未识别参数；改为实际支持的 `--fps / --start / --limit / --plain / --file / --help`。
- README 构建段两次重复 `as` / `ld` 引导与 `batool linux`，合并为一段并写明需要 binutils。

## [0.3.8] - 2026-12-14

### Removed
- 删除未被任何文档或脚本引用的 `preview/` 九张 PNG（约 696 KB），以及已完成投稿的视频材料 `docs/bilibili-文案.md`、`docs/剪辑指南.md`；仓库只保留播放器、帧工具与格式文档。
- 删除已无调用的代码与数据：x86 播放器遗留的交互菜单实现及其缓冲区、aarch64 旧字形表 `glyph_lut` 与 `shade_third` / `esc_fg`、win64 的 `def_fps` / `cmod` / `req_ms`、`entry.inc` 的 `set_buf` / `curaddr`、aarch64 帧工具的 `outbase`。
- `.gitignore` 去掉 CMake、Python 缓存与旧测试目标等历史规则，仅保留当前构建产物、素材与压缩包。

## [0.3.7] - 2026-12-14

### Fixed
- 安卓与 Windows 播放器补齐输入校验，与 x86 对齐：帧长度必须等于 `14 + 宽×高×帧数`，宽、高、帧数非 0；`--start` 超出总帧数报错退出，不再静默回绕；`--fps` 只接受 30 / 60 / 0。Windows 侧同时按 `宽×高×20` 检查 262,144 字节的输出缓冲。
- Windows 播放器打不开文件、帧头不符时改为输出提示并以非 0 退出，不再静默退出 0。
- `tools/selftest.sh` 去掉安卓段重复的 x86 负例，安卓静态版播放器改为断言行数与行宽（其渲染按终端重排，不做逐字符对照）。

### Added
- CI 的 linux job 直接运行 `tools/selftest.sh`，包含全片播完、`--limit` 越界、截断文件、非法 `--fps` 四项回归；linux / windows / android 三个 job 各上传对应二进制为构建产物。
- 发行版 `v18`：三个平台二进制由同一 commit 构建，Linux 包内 `--fps 0` 全片 197,160 行、exit 0，截断文件报 `帧文件长度不符` 并退出 1。
- README 的下载链接、一条命令与 GitHub 直链统一指向 `v18`。

## [0.3.6] - 2026-12-14

### Fixed
- Linux x86_64 播放结束越界崩溃：`g_end` 的收敛逻辑把已经 clamp 到总帧数的结果又覆盖回 `start + limit`，播到文件末尾继续按 `cur × 2400 + 14` 读 mmap 之外地址，`--fps 0` 全片播完必现 SIGSEGV（224,610 行后退出 139）。改为一处 clamp 到底，默认 `limit` 常量与 `--fps 0` 不限速均保持原样。对应现象：默认播完崩溃、`--start 6570 --limit 5000` 崩溃。
- 帧文件长度不校验：`fstat` 得到的 `st_size` 现在保留下来，要求等于 `14 + 宽×高×帧数`，否则打印 `帧文件长度不符：期望 N，实际 M` 并退出 1；同时要求宽、高、帧数均非 0。截断文件不再以段错误收场。
- `--start` 超过总帧数不再静默回绕到第 0 帧，改为报 `起始帧超出总帧数：N，共 M 帧` 并退出 1。
- 未知参数（如 `--fpss 60`）不再被吞掉，改为打印用法并退出 1。
- 输出缓冲上限：加载后检查 `宽×高×20 <= 262144`，超出打印 `分辨率超出输出缓冲上限（宽×高×20 > 262144）` 并退出 1，避免渲染越界写 `outbuf`。

### Added
- `--fps` 只接受 30、60、0，其它值报 `fps 只能是 30、60 或 0` 并退出 1。
- 用法说明补注 `--fps 0` 为不限速、`--limit 0` 为一帧都不播并退出 0。
- `tools/selftest.sh` 新增 4 项回归：全片播完行数与退出码、`--limit` 越过末尾收在文件尾、截断文件被拦（含"长度不符"）、非法 `--fps 45` 被拒。本机自检 PASS 16 / FAIL 0 / SKIP 2。

## [0.3.5] - 2026-12-14

### Changed
- 三个帧工具的输入输出缓冲改为按实际大小申请：Linux / aarch64 用 `fstat` 取文件大小后 `mmap`，Windows 用 `GetFileSizeEx` + `VirtualAlloc`，输出缓冲按头部算出的总长分配。原先 40MB / 80MB 的固定 `.bss` 上限消失，帧数或分辨率再大也不会被截断。
- 行缓冲按最大行宽 64KB 预留，Windows 侧同样调整。
- `tools/selftest.sh`、CI 的负例校验不变；本机自检仍为 PASS 12 / FAIL 0 / SKIP 2。

### Fixed
- `frames60`（aarch64）写回起点用错寄存器，导致输出 0 字节；改为末尾游标减总长。
- `frames_pack`（x86_64）输出指针在 `rep movsb` 后未保存，同样是 0 字节输出；改为单独保存起点。
- `frames_pack`（aarch64）帧数字段改为 32 位写入，超过 65535 帧不再截断。
- Windows 三个工具的栈槽位互相压盖（4 字节变量与相邻 8 字节变量重叠），帧数、起始帧被写坏；已把局部变量挪到独立槽位。
- Windows `frames60` 调用 `VirtualAlloc` 会覆盖 `r10` / `rsi`，帧数与输入指针改为从栈上重读。
- Windows `frames60` 尺寸不符时同时打印实际与预期字节数，便于定位。

## [0.3.4] - 2026-12-13

### Changed
- `frames_check` 比对失败时打印位置：`FAIL frame=503 row=10 col=10 expect=' ' got='#'`，行宽不符打印 `FAIL frame=500 row=20 len exp=80 got=0`。三个平台输出一致。
- `frames_check` 打不开文件、帧头不是 BADP、参数不够时分别给出对应提示，不再统一回一句 FAIL。
- `tools/selftest.sh` 与 CI 的负例改为校验报错里带 `FAIL frame=`；本机自检 PASS 12 / FAIL 0 / SKIP 2。

## [0.3.3] - 2026-12-13

### Changed
- Windows 帧工具不再经 CRT：`_start` 直连 kernel32，参数由 `GetCommandLineA` 自行切分，`argc` 含程序名，与常规 argv 一致。
- Windows 读文件改为 8MB 分块读取并带 40MB 缓冲上限，越界直接报错；建文件/读文件失败分别回传系统错误码。
- `frames_check` 的行指针改为 64 位运算，文本游标按行尾换行推进，行尾空格仍忽略；比较不再逐段重扫，61 帧跑完约 3 秒。

### Fixed
- `frames60` 在 Linux / aarch64 上按 `argc` 判断参数：无参数时走默认路径，不再把环境区指针当成输入文件名。
- `tools/selftest.sh` 改用以 `./` 开头的产物路径，`frames60 生成` 一项恢复为真实通过。

### Verified
- Windows（GitHub Actions `windows-latest` + msys2，真编真跑）：`frames60` 输出与 `data/frames60.bin` 逐字节一致（31,545,614 字节）；`frames_pack` 输出与 `data/frames.bin` 逐字节一致（15,772,814 字节）；`frames_check` 正例 `OK`、起始帧错位 `FAIL`；播放器 `BADAPPLE_PLAIN=1` 的文本与 Linux 版哈希一致。
- Linux x86_64、aarch64（qemu）三件套仍为逐字节一致。

## [0.3.2] - 2026-12-13

### Added
- 帧工具补齐另外两个平台：`asm/tools/aarch64/*.S`（安卓，NDK clang + 直连 syscall）、`asm/tools/win64/*.S`（Windows，kernel32 直连调用），参数与输出跟 x86_64 版一致。
- `tools/build_tools.sh` 支持 `linux|android|windows|all` 四个目标，按平台分目录产出。

### Changed
- 自检加了一段跨平台工具验证：aarch64 的 `frames60` 与 `data/frames60.bin` 逐字节比对、`frames_check` 正反用例各跑一次。

### Verified
- aarch64 `frames60`：输出与 `data/frames60.bin` 逐字节一致（31,545,614 字节）。
- aarch64 `frames_pack`：输出与 `data/frames.bin` 逐字节一致。
- aarch64 `frames_check`：正例 `OK`、起始帧错位 `FAIL`。
- `tools/selftest.sh`：PASS 11 / FAIL 0 / SKIP 2。

## [0.3.1] - 2026-12-13

### Changed
- 帧复制、帧打包、画面比对三个工具改成 x86_64 汇编（`asm/tools/*.S`，`tools/build_tools.sh` 编译），仓库不再有 Python。
- 视频 / PNG 序列的帧生成改为 `tools/make_frames.sh`、`tools/extract_frames.sh`：ffmpeg 解码，汇编装包。

### Verified
- `frames60` 生成的文件与旧版逐字节一致（31,545,614 字节）。
- `frames_pack` 用裸灰度重组 `frames.bin`，与仓库文件逐字节一致。
- `frames_check` 对 Linux 30/60 两档 61 帧判定通过，错帧能报 FAIL。
- `selftest.sh` PASS 7 / FAIL 0 / SKIP 2，脚本内无 python3。

## [0.3.0] - 2026-12-13

### Added
- Linux：按帧率自动选音轨，60fps 用 audio_60.pcm。
- Windows：waveOut 音频（winmm），整条音轨一次入队。
- 安卓：AAudio 音频，动态链接 libaaudio；另出静态兜底版。
- 发行包改成三平台 × 30/60 共六个，每个自带帧数据和对应音轨。

### Verified
- Linux 30/60：61 帧逐字符 0 差异；音频字节与音轨完全一致。
- 安卓静态版 30/60：qemu 下 0 差异。
- Windows 30/60（wine）：画面 0 差异，waveOut 输出与音轨字节一致。
- selftest 15 项全过。

## [0.2.1] - 2026-12-13

### Added
- `tools/package.sh`：按平台打发行包，包里带帧数据和说明。
- `tools/selftest.sh` + `tools/verify_frames.py`：一次跑完三平台构建、逐帧对照、音频字节校验。
- README 补每个平台的一条命令、环境要求、列宽限制。

### Verified
- selftest 8 项全过：Linux 61 帧 0 差异、节奏 2.05s、音频字节一致；安卓 qemu 0 差异；Windows 导入表仅 KERNEL32。

## [0.2.0] - 2026-12-13

### Changed
- 播放器改为纯汇编实现，删除全部 C++ 源码、CMake 工程和安装脚本。
- 三个平台各一个 .S：Linux（系统调用 + ALSA）、Android aarch64（系统调用，静态 PIE）、Windows x64（kernel32）。

### Added
- Linux 版音频：`tools/make_pcm.sh` 把 mp3 转成裸 PCM，播放器按帧节奏写 ALSA，不再依赖外部播放器进程。

### Verified
- Linux 本机：61 帧 2.046 秒；`--plain` 与逐帧解码逐字符一致；ALSA 写入的 182280 字节与源 PCM 完全相同。
- Android aarch64 在 qemu-aarch64 下：61 帧 2.049 秒，字符逐帧一致。
- Windows：PE32+ 交叉编译通过，导入表只有 kernel32。

## [0.1.13] - 2026-12-12

### Changed
- 移除音频链路里遗留的变速参数与 WAV 兜底逻辑；安装脚本不再拉取或复制旧 WAV。
- 菜单副标题改为「两档帧率」，与实际 30 / 60 两档一致。

### Verified
- qemu-user aarch64 仿真下全量跑通 30 / 60 两档，退出码 0，无段错误；57 项自测全部通过。
- 画面专项审计：帧数据完整；两档捕获流越界坐标 0、非法字符 0；增量渲染无残留（1:1 采样恒等、缩放值域、两帧 delta 网格回归均覆盖）。

## [0.1.12] - 2026-12-12

### Changed
- 精简为 30 / 60 两档，移除 120 / 240 档及其音轨；两档音轨时长已对齐，不再做变速。

### Fixed
- 网格切换时先清掉旧画面，避免上一轮残留的字符留在屏幕上。
- 帧索引越界保护；音频子进程非阻塞回收并强制兜底。

## [0.1.11] - 2026-12-12

### Changed
- 启动菜单重做为居中面板：标题、副标题、高亮选项行与底部操作提示，排版更整齐。
- 光标全程保持隐藏，播完返回终端前不再冒出白色光标块。

### Fixed
- 帧索引增加越界保护，越界帧直接跳过，避免读到帧数据之外。
- 音频子进程改为非阻塞回收，超时后强制结束，不再卡在等待回收上；增加崩溃信号兜底处理。
- 帮助文本补全为 30 / 60 / 120 / 240 四档。

## [0.1.10] - 2026-12-12

### Changed
- 播放时钟以音频起播为基准：渲染跟不上时丢帧追平，画面不拖在音频后面，避免音画越拉越远。
- 选中的音轨与变速会输出到终端 stderr，便于核对实际用了哪条音轨。
- 安装脚本发现任一音轨缺失时自动重拉素材整包，不再只补单条。

### Fixed
- 清屏后重新隐藏光标，避免画面上残留跳动的光标块。
- 菜单数字提示补全到 1 / 2 / 3 / 4。

## [0.1.9] - 2026-12-12

### Changed
- 渲染改为增量重绘：逐行比对亮度，只输出变化的格子，颜色不变时复用上一次的 SGR。手机竖屏整片输出由 33MB 降到 11MB，240 帧档由约 42MB 降到 8MB。
- 颜色按帧率自适应量化：120 帧及以上用 8 档，其余 32 档，输出再省一截。
- 起播对齐：经 mpv IPC 查到音轨真正出声后才起画面（`--no-sync` 可关）。
- 素材改为 MP3 音轨为主，素材包由 21MB 降到约 6MB；下载判定阈值从 20KB/s 放宽到 1KB/s，直链失败自动走三个加速镜像续传。

 - 2026-12-12

### Added
- 240 帧档（8 倍速，约 12 秒）与对应专用音轨 `assets/audio_240.mp3`，菜单与 `--fps 240` 均可直接选。

## [0.1.7] - 2026-12-12

### Added
- 启动交互菜单：不带 `--fps` 启动时列出 30 / 60 / 120 三档（原速 / 2 倍速 / 4 倍速，带时长），方向键或数字 1·2·3 选择，回车开播，音轨自动跟随所选帧率。

### Changed
- 安装脚本装完直接进菜单，不再默认按 60fps 起播。

## [0.1.6] - 2026-12-12

### Added
- 30 / 60 / 120 三档帧率各配一条专用同步音轨（`assets/audio_60.mp3`、`assets/audio_120.mp3`，30fps 用 `audio.wav`），播放时按帧率自动挑选，音画同时开始同时结束。
- 其它帧率找不到专用音轨时，退回默认音轨并按 `fps / 音轨等效帧率` 同步变速。

### Changed
- 素材包补入各档音轨（约 21MB），文档同步说明。

## [0.1.5] - 2026-12-12

### Fixed
- 画面闪白与残影：改为逐行光标绝对定位输出，不再打印换行填充整屏。手机终端上报高度常大于可见高度，旧写法每帧多出的行会触发滚屏，表现为闪白和半屏残留。
- 运行到一半声音消失：音轨时长与画面时长不一致时，按 `fps / 源帧率` 给音轨同步变速，音画同时结束；源片约 29.97fps，`--fps 60` 即 2 倍速快放。
- 结尾致谢残影：清屏补 `ESC[3J` 清回滚缓冲，致谢改用光标绝对定位，画面不会再留一半在半屏。
- 终端尺寸优先取 `STDOUT`，非 TTY 或探测失败时回退 `STDIN`。

## [0.1.4] - 2026-12-12

### Added
- 结尾致谢画面：播完一遍后清屏居中显示「Bad Apple!!／感谢大家的观看／署名与仓库地址」，停留 5 秒后退出。
- `--outro 文本` 自定义致谢内容（`\n` 表示换行），`--no-outro` 关闭。
- 致谢画面按 UTF-8 显示宽度居中与截断，窄终端不会折行错位。
- 默认致谢内容为：Bad Apple!!／感谢大家的观看／导演、编剧、主演、剪辑、配乐、后期（作者）／仓库地址。

### Changed
- 默认播一遍即结束；`--loop` 仍然可用，循环时不插入致谢画面。

## [0.1.3] - 2026-12-12

### Changed
- README 重写「环境要求」为表格清单，明确系统、编译器、终端、磁盘、安卓版本与素材说明。
- README「快速开始」改名「开箱即用」，三条执行方式各自独立可用，说明全流程无需交互。
- `install.sh` 启动前打印下次播放命令，头部注释补充可覆盖的环境变量。
- 删去 README 与自测记录中的解释性内容，已知限制同步更新。

## [0.1.2] - 2026-12-12

### Changed
- 合并入口：删除与 `install.sh` 功能重叠的 `setup.sh`，安装、编译、运行统一由 `install.sh` 负责。
- Termux 依赖由 `alsa-utils` 改为 `mpv`（`aplay` 在 Termux 打不开声卡，装了也无声）。
- README「快速开始」重写为三种运行方式：Termux 一条命令、已安装后直接运行、保留源码在本地。

## [0.1.1] - 2026-12-12

### Fixed
- Termux 下没有声音：`aplay` 打不开声卡，改为按平台探测后端，Android/Termux 优先 `mpv --ao=opensles`，其次 `termux-media-player`；`--loop` 时音轨同步循环（`--loop-file=inf`）。音频子进程改为直接 `execvp`，不再经 shell。

### Added
- GitHub Actions 编译检查：gcc/clang 分别编译多文件版与单文件版，警告级别 `-Wall -Wextra -Wpedantic`。
- Android NDK 交叉编译脚本 `tools/build_android.sh`，覆盖 aarch64 / armv7a / i686 / x86_64 四架构，静态链接 C++ 运行时，仅依赖 Bionic `libc/libm/libdl`。
- 渲染耗时基准 `tools/bench_render.cpp`：主机编译运行，统计纯字符拼接单帧耗时（不含节拍等待与终端输出）。
- 预览工具 `export_preview.py` 字体路径增加候选与默认字体回退，适配无 DejaVu 字体的环境。
- 渲染层按终端网格等比缩放整帧、居中留白：终端不小于源帧时 1:1 映射，缩小按重叠面积加权聚合亮度平滑映射；修复居中视图内采样偏移，不再因窗口不足直接退出。
- 单元测试 `tests/test_core.cpp`：覆盖字符分级阈值、LUT 边界、帧头解析、有效/损坏数据加载、参数解析兜底、1:1 渲染一致性，共 35 项断言，接入 CI 编译运行。
- 素材包通过本仓库 Release 分发（`data/frames.bin`、`assets/audio.wav`），`install.sh` 默认自动下载。
- 单文件平铺生成脚本 `tools/build_single_file.py`，由模块化源码重新合并 `main_all.cpp`，保证双形态一致。
- 音轨升级为 44100Hz 立体声 PCM WAV，不再降混单声道 / 降到 22050Hz，减少重采样损失。

### Changed
- 补全各翻译单元显式头文件：`player.hpp` 的 `<algorithm>`、`movie.hpp` 的 `<ios>`、`audio.hpp` 的 `<signal.h>` 与 `<sys/types.h>`。
- 文档据实标注：后台音频依赖 `fork/exec/kill` 等 POSIX 接口，原生 Windows 不可直接编译，需 WSL/MSYS2 POSIX 环境。
- README 顶部移除 Last commit、Platform 两个冗余动态徽章，保留 License、C++17、Build 信息徽章。
- `install.sh` 素材地址默认指向 Release 素材包，仍可用环境变量 `PACK_URL` / `DATA_URL` / `AUDIO_URL` 覆盖。
- `install.sh` 中 ffmpeg 降为可选音频后端：安装失败仅告警，不再阻断编译与画面；基础后端为 alsa-utils（aplay）。

### Notes
- CI 只做编译检查，不运行播放；帧数据与音轨可从 Release 素材包获取，或由 `tools/` 从自备源片生成。

## [0.1.0] - 2026-12-11

### Added
- 终端字符动画播放器（C++17，零第三方图像库依赖），离线读取预生成二进制帧数据。
- 模块化分层：`args` / `movie` / `renderer` / `player` / `audio`，header-only 组件。
- 节拍器基于 `steady_clock` + `sleep_until`，帧间漂移自动补偿、不累积。
- 整帧缓冲拼接后单次 `write` 输出，减少系统调用；像素与帧缓冲跨帧复用。
- RAII 光标守卫，正常退出或异常中断均恢复光标；`SIGINT/SIGTERM` 优雅退出。
- 帧数据逐项校验：魔数 / 版本 / 宽高 / 帧数 / 帧字节完整性，损坏即报错非零退出。
- 内置主题音效：后台进程起播，按 `aplay` → `ffplay` 顺序探测后端；无后端时静默降级。
- 伪彩色渲染：源片为纯黑白，按亮度查内置 256 级暖调 LUT 上色；四档强阈值字符分级，剪影层次清晰；支持真彩色 / 256 色灰度模式。
- 帧格式升级 `BADP` v2：每像素 1 字节亮度流，替代旧 2bit 三级灰度。
- 命令行参数：`--data` `--fps` `--limit` `--loop` `--dump` `--info`
  `--no-audio` `--audio`。
- 帧生成器 `tools/extract_frames.py`（视频 / PNG 序列 → `BADP` v2 二进制）。
- 单帧字符画导出工具 `tools/export_preview.py`。
- 一键脚本 `setup.sh`：自动识别环境并安装编译器与音频后端后编译。
- 合并单文件版 `src/single-file/main_all.cpp`，可直接贴入图形化 IDE 编译。

### Changed
- 默认路径、参数边界与退出码集中到 `config.hpp`；数值参数解析兜底，非法输入给出明确报错。
- 补充 `.gitattributes`（LF 换行与二进制识别）与 `CONTRIBUTING.md` 贡献规范。

### Notes
- 帧数据与音轨由 `tools/` 从自备源片生成。
