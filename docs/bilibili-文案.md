# B 站投稿材料

## 成片
- 文件：badapple-v16-nyan.mp4
- 4:02（242.4s），1920×1080，30fps，h264 + aac
- 结构：彩虹猫开场 → 片名卡 → 终端实跑 → 完整正片 → 致谢页

## 标题
我居然用 16KB 汇编写了个播放器，在终端里放完了 Bad Apple😱

## 简介

播放器本体 17KB（17192 字节），aarch64 汇编，跑起来只吃终端。

6572 帧是提前按 80×30 采样好的亮度数据，播放时每格算上下左右四邻的亮度差：边缘陡的地方落星点勾轮廓，平的地方用字符抖动填层次，暖色按亮度分七档。声音是一条 24kHz 单声道 PCM，直接推给系统音频接口。

30 帧和 60 帧两档同长，60 帧档每帧重复一次。开头那段彩虹猫用的是原版音效。

开源：https://github.com/Caesar1486/badapple-terminal-player

三个平台各一条命令，建目录、下载、解压、清包、赋权、启动全在里面：

安卓 arm64：
mkdir -p ~/badapple && cd ~/badapple && curl -fsSL -o ba.tar.gz https://aka.doubaocdn.com/s/lcGpVYDYOQ && tar -xzf ba.tar.gz && rm -f ba.tar.gz && chmod +x badapple_arm64 && ./badapple_arm64

Linux x86_64：
mkdir -p ~/badapple && cd ~/badapple && curl -fsSL -o ba.tar.gz https://aka.doubaocdn.com/s/Eped6Se8r9 && tar -xzf ba.tar.gz && rm -f ba.tar.gz && chmod +x badapple_asm && ./badapple_asm

Windows 10/11（PowerShell）：
$d="$env:USERPROFILE\badapple"; mkdir $d -Force | Out-Null; cd $d; curl.exe -fsSL -o ba.zip https://aka.doubaocdn.com/s/MQ9JeixDfl; Expand-Archive ba.zip -Force; Remove-Item ba.zip; .\badapple.exe

## 分区
科技 → 计算机技术

## 标签
BadApple、字符画、汇编、终端、Linux、复古、开源项目、编程

## 置顶评论
播放器 17KB，帧数据 15.7MB 是提前采样的，音频 10.5MB 直接推给系统音频接口。菜单按 1 是 30 帧，按 2 是 60 帧。包在简介那行命令里。跑起来画面会按终端尺寸铺满，键盘弹出收回自动重排。
