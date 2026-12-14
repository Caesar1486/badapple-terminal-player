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

60fps 档不另存数据：播放器读同一份 `frames.bin`，帧号取 `i >> 1`，每帧写两次，音轨按每帧 400 采样推进。

由此 60 档的帧号空间是 0–13143，本文与 README 都称它为**虚拟帧号**：`i` 与 `i+1` 映射到同一源帧 `i >> 1`，`--start` / `--limit` 在这个空间里取值。`frames.bin` 里没有虚拟帧，只有 6572 个源帧。

## 生成与校验

```bash
build/media make_frames badapple.mp4          # 视频 → 裸灰度 → BADP v2
build/media extract_frames "frames/%04d.png"
build/batool build_tools linux                # 两个工具 → build/frames_pack 等
sha256sum data/frames.bin                     # 与上表比对
build/frames_check out.txt data/frames.bin 500 61   # 画面与帧数据一致性
```

`frames_pack`、`frames_check` 两个工具在 `asm/tools/` 下各平台各一份，参数、输出、退出码一致，由 `build/batool build_tools` 编出。
