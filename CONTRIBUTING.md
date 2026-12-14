# 贡献指南

## 提交前必须做到

三条都要能复现，缺一条不算完成。

**1. 自检全量通过**

```bash
cc -O2 -o build/selftest tools/selftest.c && ./build/selftest
```

最后一行形如 `PASS <n>  FAIL 0  SKIP 1`。FAIL 必须为 0；PASS 数不得少于改动前的数量。想加断言就往上加，不能删。

改一版想立刻看结果，可以用 `--quick`：约十秒，跳过素材下载、全片播放与其它平台构建，SKIP 为 3。它只够判断"有没有改坏"，提交前仍跑一次全量。

**2. 数据和音轨的 sha256 不变**

```bash
sha256sum data/frames.bin assets/audio.pcm
```

与 `docs/BADP.md` 的参考表逐字比对。确实是改数据本身的提交，要在提交信息里说明改了什么、为什么改。

**3. 提交信息写明落点**

指出改动落在数据流的哪一段：读取 → 解码 → 光栅化 → 着色 → 写出 → 音频。并给出二进制体积变化，例如 `17,664 → 17,920 B`。

## 关于检查规则的例外

CI 的 `docs` job 用三条确定性断言守住文档引用。规则出现假阳性时，**只允许加路径级例外**（例如 `':!CHANGELOG.md'`，因为历史记录本来就该保留旧名字）；**内容级例外一律不加，改成改措辞**。

例外一旦为某句话开口子，下一次就会为第二句话开口子，lint 慢慢变成摆设。断言命中自己时，先改措辞：把被检查的字面量从检查器的注释和错误消息里拿掉，换成描述性说法。拆字符串只解决 pattern 那一处，注释和错误消息照样命中，不够用。

## 三份源码

| 文件 | 平台 | 接口 |
| --- | --- | --- |
| `asm/x86_64/badapple.S` | Linux | 系统调用 + ALSA |
| `asm/aarch64/badapple.S` | Android | 系统调用 + AAudio |
| `asm/win64/badapple.S` | Windows | kernel32 + winmm |

三份互不共享代码，指令集和调用约定都不同。改渲染逻辑必须三处一起改，否则同一帧在三个平台上会输出不同字符。只改一处又在提交信息里写“三平台已对齐”，算作假。

## 构建

```bash
as --64 -o build/batool.o asm/batool/build_asm.S && ld -s -o build/batool build/batool.o
build/batool linux
build/batool windows
ANDROID_NDK=/path/to/ndk build/batool android
```

Linux 需要 `as`、`ld`、`libasound`；Windows 需要 `binutils-mingw-w64`；安卓需要 NDK。

## 提交

一个提交只做一件事，标题写清楚改了什么。不要出现“优化”“完善”“修复一些问题”这类无法验证的措辞。