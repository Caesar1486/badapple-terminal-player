# 汇编版原型（实验性）

用纯系统调用的汇编重写播放器核心，与 C++ 版功能对齐的进度如下。

## 目录

- `x86_64/badapple_dump.asm` — x86_64 Linux 汇编（NASM），云端已真实编译运行，
  输出与 C++ 版参考帧逐格一致（MD5 相同）。
- `aarch64/badapple_dump.S` — aarch64 安卓汇编（GAS/NDK clang），已通过汇编链接检查，
  但本环境无法运行安卓 Bionic 程序，**真机表现未验证**，需在 Termux 实测后再分发。

## 编译

### x86_64（云端可跑）

```bash
nasm -f elf64 -o dump_x86.o x86_64/badapple_dump.asm
ld -static -o badapple_dump_x86 dump_x86.o
./badapple_dump_x86
```

### aarch64（NDK，仅链接级检查）

```bash
$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android24-clang \
  -nostdlib -static-pie -o badapple_dump_arm64 aarch64/badapple_dump.S
```

## 现状与边界

- 目前汇编原型只覆盖：打开帧数据、解析 BADP v2、四档字符分级、逐行输出字符画。
- 尚未用汇编实现：面积加权缩放、伪彩色 LUT、增量重绘、时钟同步、`mpv` 音频子进程、
  方向键菜单、致谢画面、信号处理。这些仍以 `src/` 下的 C++ 版为准。
- 除 x86_64 原型外，其余架构与安卓真机行为均未在云端验证，不要把未实测的汇编二进制当成正式包。
