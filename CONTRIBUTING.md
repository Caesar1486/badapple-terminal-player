# 贡献指南

## 改哪里

三个平台各一份源码，互不共享头文件：

- `asm/x86_64/badapple.S` — Linux
- `asm/aarch64/badapple.S` — Android
- `asm/win64/badapple.S` — Windows

改渲染逻辑时三份一起改，保持输出一致。

## 构建

```bash
as --64 -o build/batool.o asm/batool/build_asm.S && ld -s -o build/batool build/batool.o
./build/batool linux
./build/batool windows
ANDROID_NDK=/path/to/ndk ./build/batool android
```

Linux 需要 `as`、`ld`、`libasound`；Windows 需要 `binutils-mingw-w64`；安卓需要 NDK。

## 自测

```bash
./build/badapple_asm --plain --limit 1 --no-audio | wc -l    # 应为 30
./build/badapple_asm --plain --limit 61 --no-audio | md5sum  # 与其他平台比对
```

改完提交前跑一遍，帧内容变了要说明原因。

## 提交

一个提交只做一件事，标题写清楚改了什么。
