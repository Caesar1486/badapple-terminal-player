# 汇编源码

三个平台各一份，都是单文件。

- `x86_64/badapple.S` — Linux，系统调用 + ALSA（`snd_pcm_*`）直推 PCM
- `aarch64/badapple.S` — Android / Termux，AAudio 输出声音；另编一份 static-pie 无音频兜底
- `win64/badapple.S` — Windows x64，kernel32 + winmm（`waveOut`）

Linux 版不带参数直接播放；安卓与 Windows 不带参数先出菜单，`1` 播 30 帧，`2` 播 60 帧，`3` 退出。

编译走 `build/batool`，用法见仓库根目录 README。
