# 贡献指南

感谢关注本项目。提交改动前请先确认本地能干净编译、既有行为不受影响。

## 开发环境

- 播放器：支持 C++17 的 g++ / clang++；依赖 POSIX API，无第三方图像库。
- 生成器：Python 3.8+，依赖 `Pillow`、`numpy`，外部命令 `ffmpeg`。

## 本地构建

```bash
# 直接编译
g++ -std=c++17 -O2 -Wall -Wextra -Wpedantic src/main.cpp -o badapple

# 或 CMake
cmake -S . -B build && cmake --build build -j
```

## 代码约定

- 分层保持现状：`args`（解析）/ `movie`（数据）/ `renderer`（渲染）/ `player`（节拍播放）/ `audio`（音频），默认值与常量集中在 `config.hpp`。
- 新增选项需在 `args.hpp` 解析、`README.md` 参数表与 `--help` 文本三处同步。
- 编译选项保持 `-Wall -Wextra -Wpedantic`，不引入新警告。
- 错误走 `std::runtime_error`，由 `main` 统一捕获并以非零退出码返回，不裸抛异常。

## 提交信息

- 一行简述改动，必要时正文补充动机；不写与代码无关的空话。
- 一个提交只做一类改动，便于回溯。

## 素材

原始音视频及其提取的帧、音轨**不随仓库分发**；仓库仅含源码、工具与文档。本地生成的 `data/`、`assets/` 已被 `.gitignore` 排除。
