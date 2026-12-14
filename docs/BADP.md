# BADP v2 数据格式

播放器读的帧文件是自定义容器，后缀统一用 `.bin`。全部整数为小端。

## 文件布局

```
偏移   长度        内容
0      4           magic，"BADP"（0x50444142）
4      2           version，当前为 2
6      2           width，列数
8      2           height，行数
10     4           frame_count，帧数
14     宽 × 高 × 帧数   帧数据
```

帧数据按帧连续存放，每帧 `width × height` 字节，行优先，原点在左上角。每个字节是亮度索引，取值 0–255。两个平台族取位方式不同：

- Linux 与 Windows：取高 3 位（`v >> 5`）索引 8 档字符表 ` .:-=+*#`，再用整个字节在 7 个颜色锚点 `0, 180, 380, 580, 750, 880, 1000` 之间插值出前景色；
- 安卓：取高 6 位（`v >> 2`），映射到 2×2 图案的 5 档，按终端行列重排后铺满，不上色。

## 不变量

- 文件长度必须等于 `14 + width * height * frame_count`；
- `width`、`height` 均大于 0，`frame_count` 大于 0；
- magic 必须为 `BADP`，否则视为格式错误。

## 两份参考数据

| 文件 | 帧数 | 字节数 | sha256 |
| --- | --- | --- | --- |
| `data/frames.bin` | 6572 | 15,772,814 | `dc4434d0d8179537f3fbe619e6f1539937eeb61b8a0174c27843fd61a459dca5` |
| `data/frames60.bin` | 13144 | 31,545,614 | `ef82721a1aef798dd7fcc13f2fe4662521e894f9fb289350d98157ccbefb2eeb` |

`frames60.bin` 与 `frames.bin` 只有头部帧数不同：每帧按顺序复制一份，时长不变，给 60fps 档使用。

## 生成与校验

```bash
build/media make_frames badapple.mp4          # 视频 → 裸灰度 → BADP v2
build/media extract_frames "frames/%04d.png"
build/batool build_tools linux                # 三个工具 → build/frames60 等
build/frames60                                # 生成 frames60.bin
sha256sum data/frames.bin data/frames60.bin   # 与上表比对
build/frames_check out.txt data/frames.bin 500 61   # 画面与帧数据一致性
```

`frames60`、`frames_pack`、`frames_check` 三个工具在 `asm/tools/` 下各平台各一份，参数、输出、退出码一致，由 `build/batool build_tools` 编出。
