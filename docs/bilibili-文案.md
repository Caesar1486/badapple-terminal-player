# B 站投稿材料

## 成片
- 文件：badapple-完整版-正式版.mp4
- 时长 235.5s（3:55），1920×1080，30fps，h264 + aac，约 67MB
- 结构：彩虹猫开场 → 片名卡 → 终端实跑 → 完整正片 → 致谢页

## 标题
我居然用 C++ 在终端里把《Bad Apple!!》放完了😱

## 简介

这次用 C++17 在终端里把《Bad Apple!!》放完了，6572 帧全是字符画，没装第三方图像库，终端 ANSI 真彩色，音轨内置在程序里。

开头是终端实跑：命令敲下去，启动信息、选 30 帧档、加载音轨都在画面里；后面完整放一遍，一帧没剪。

手机 Android 13 Termux 免 Root 能跑，Linux x86_64 能直接编译，macOS / WSL 也一样。终端要支持 ANSI 真彩色，建议横屏。

用到 C++17；帧数据用 Python 3.12 + ffmpeg 处理；音频 MP3 44.1kHz 立体声；成片 h264 + aac，1920×1080，30fps。

仓库：https://github.com/Caesar1486/badapple-terminal-player

想自己跑一遍：

Termux 一条命令（装依赖、下素材、编译、安装，中途不用输东西）：
```
d="${TMPDIR:-$PREFIX/tmp}/ba-src"; rm -rf "$d"; mkdir -p "$d" && curl -fsSL https://codeload.github.com/Caesar1486/badapple-terminal-player/tar.gz/refs/heads/master | tar -xz -C "$d" --strip-components=1 && cd "$d" && bash install.sh; cd ~; rm -rf "$d"
```

已经装过，直接播：
```
cd ~/badapple && ./badapple
```

参数：`--fps 30/60` 选帧率，`--loop` 循环，`--help` 看全部参数。

## 分区
科技 → 计算机技术（次选：动画 → 综合）

## 标签
BadApple、BadApple终端版、字符动画、C++、终端、Termux、安卓、开源项目、编程、Linux、自制程序

## 置顶评论
程序和素材都在仓库里，按 README 装完就能自己跑一遍。跑不通、画面叠字或者没声音，先看 README 常见问题，还不行评论区说。觉得还行，三连走一个。

## 投稿步骤
1. B站 App 底部「+」→ 上传视频，选成片 mp4
2. 标题、简介、标签、分区、封面依次填好；发布前预览一遍
3. 发布后发出置顶评论并置顶
