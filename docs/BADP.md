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

帧数据按帧连续存放，每帧 `width × height` 字节，行优先，原点在左上角。每个字节是亮度索引，取值 0–255：

- 字符档位取高 2 位（`v >> 6`），映射到 `" .*#"` 四档；
- 颜色档位用整个字节在 7 个锚点之间插值，Linux / Windows 版着色，安卓版用星点与细纹填充。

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
bash tools/make_frames.sh badapple.mp4        # 视频 -> 裸灰度 -> BADP v2
bash tools/extract_frames.sh "frames/%04d.png"
bash tools/frames60                           # 生成 frames60.bin
sha256sum data/frames.bin data/frames60.bin   # 与上表比对
bash tools/frames_check out.txt data/frames.bin 500 61   # 画面与帧数据一致性
```

三个平台各有 `frames60`、`frames_pack`、`frames_check`，参数、输出、退出码一致。
