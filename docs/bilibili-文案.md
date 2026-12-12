# B 站发布文案

## 标题（三选一）

1. 手机终端里播完一整支 Bad Apple!!（C++ 手写）
2. 不用图像库，纯字符在终端重播 Bad Apple!!
3. Termux 实战：一条命令在安卓上跑 Bad Apple 字符动画

## 简介

在终端里用字符把《Bad Apple!!》逐帧拼出来，30 / 60 两档帧率，带原曲音轨，手机免 Root 直接跑。

视频顺序：先放几段画面抓眼球，再给终端里的安装启动命令，最后完整播一遍。

**运行环境**
- 手机：Android 13，Termux，免 Root；桌面端 Linux x86_64 可构建，macOS / WSL 同理
- 终端：支持 ANSI 真彩色，建议横屏

**技术栈**
- 主程序：C++17，g++ 11.4 / clang 编译；安卓用 NDK r26d clang 交叉编译 aarch64 / armv7a / i686 / x86_64
- 素材工具链：Python 3.12（Pillow、numpy）+ ffmpeg
- 实验性底层原型：x86_64 NASM 汇编、aarch64 GAS 汇编
- 音轨：MP3，44.1kHz 立体声；成片 h264 + aac，1920×1080，30fps
- 不依赖第三方图像库；音频后端按平台探测 mpv / ffplay / aplay，没有后端时画面照常、静音播放

**源码仓库**
github.com/Caesar1486/badapple-terminal-player

## 标签

BadApple、终端、字符动画、C++、Termux、安卓、开源项目、编程、自制程序、Linux

## 置顶评论（可选）

程序和素材都在仓库里，Termux 一条命令装完直接播；遇到画面堆叠或没声音，看 README 常见问题。觉得不错点个 Star。
