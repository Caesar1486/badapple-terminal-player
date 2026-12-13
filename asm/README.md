# 汇编源码

三个平台各一份，都是单文件、无 C 运行时。

- `x86_64/badapple.S` — Linux，系统调用 + ALSA（`snd_pcm_*`）直推 PCM，带音频
- `aarch64/badapple.S` — Android / Termux，static-pie，纯系统调用，目前只出画面
- `win64/badapple.S` — Windows x64，只调 kernel32，目前只出画面

编译走 `tools/build_asm.sh`，用法见仓库根目录 README。

旧的 `badapple_dump.*` 原型（只输出单帧灰度字符）已删除，功能被上面三份完整播放器覆盖。
