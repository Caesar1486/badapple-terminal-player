// renderer.hpp — 伪彩色帧解包、字符分级与 ANSI 拼接
#pragma once
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <string>
#include "movie.hpp"

namespace ba {

// 字符分级：暗部实心、边缘过渡、亮部留白（强阈值，剪影干净）
// L 区间: 0..63 '#' / 64..127 '*' / 128..191 '.' / 192..255 ' '
inline constexpr char SHADE_CHARS[4] = {'#', '*', '.', ' '};

// 伪彩色 LUT 锚点（亮度 0..1 -> RGB），暖调；与 tools/extract_frames.py 一致
inline constexpr std::array<std::array<double, 4>, 7> LUT_ANCHORS = {{
    {0.00,  59,  10,  10},
    {0.18, 122,  31,  31},
    {0.38, 181,  70,  46},
    {0.58, 217, 130,  74},
    {0.75, 232, 176, 106},
    {0.88, 242, 217, 168},
    {1.00, 251, 243, 226},
}};

// 256 级伪彩色 RGB LUT（启动时线性插值一次）
inline const std::array<std::array<uint8_t, 3>, 256>& pseudo_lut() {
    static const std::array<std::array<uint8_t, 3>, 256> lut = [] {
        std::array<std::array<uint8_t, 3>, 256> out{};
        for (int i = 0; i < 256; ++i) {
            const double t = i / 255.0;
            int a = 0;
            while (a + 1 < 7 && LUT_ANCHORS[a + 1][0] < t) ++a;
            const double x0 = LUT_ANCHORS[a][0];
            const double x1 = LUT_ANCHORS[a + 1][0];
            const double k = (x1 > x0) ? (t - x0) / (x1 - x0) : 0.0;
            for (int c = 0; c < 3; ++c) {
                const double v = LUT_ANCHORS[a][c + 1] +
                    k * (LUT_ANCHORS[a + 1][c + 1] - LUT_ANCHORS[a][c + 1]);
                out[i][c] = static_cast<uint8_t>(v < 0 ? 0 : v > 255 ? 255 : v);
            }
        }
        return out;
    }();
    return lut;
}

inline char shade_char(uint8_t luma) noexcept {
    int idx = luma / 64;  // 0..3 四档强阈值
    if (idx < 0) idx = 0;
    if (idx > 3) idx = 3;
    return SHADE_CHARS[idx];
}

// 把第 idx 帧拼成可直接输出的 ANSI 文本（复用缓冲）。
// 按目标终端网格 cols×rows 等比缩放、居中留白；truecolor 控制 24 位真彩色 / 256 色索引。
inline void compose_frame(const Movie& m, uint32_t idx,
                          std::string& out, bool truecolor, int cols, int rows) {
    out.clear();
    const auto& packed = m.packed[idx];
    const int w = m.width, h = m.height;
    const auto& lut = pseudo_lut();

    // 等比 fit：取宽高方向较小缩放比，保证不变形
    const double scale = std::min(static_cast<double>(cols) / w,
                                  static_cast<double>(rows) / h);
    int sw = std::max(1, static_cast<int>(std::round(w * scale)));
    int sh = std::max(1, static_cast<int>(std::round(h * scale)));
    sw = std::min(sw, cols);
    sh = std::min(sh, rows);
    const int x0 = (cols - sw) / 2;
    const int y0 = (rows - sh) / 2;

    for (int ty = 0; ty < rows; ++ty) {
        for (int tx = 0; tx < cols; ++tx) {
            // 缩放区外留白，不上色，避免背景色块
            if (tx < x0 || tx >= x0 + sw || ty < y0 || ty >= y0 + sh) {
                out.push_back(' ');
                continue;
            }
            // 最近邻采样回源帧
            const int sx = std::min(w - 1, tx * w / sw);
            const int sy = std::min(h - 1, ty * h / sh);
            const uint8_t l = packed[sy * w + sx];
            const auto& c = lut[l];
            if (truecolor) {
                out.append("\033[38;2;");
                out += std::to_string(c[0]); out.push_back(';');
                out += std::to_string(c[1]); out.push_back(';');
                out += std::to_string(c[2]);
            } else {
                // 256 色兼容模式：亮度映射到灰阶 232..255，避免彩色错乱
                const uint8_t gray = static_cast<uint8_t>(232 + l * 23 / 255);
                out.append("\033[38;5;");
                out += std::to_string(gray);
            }
            out.push_back('m');
            out.push_back(shade_char(l));
        }
        out.append("\033[0m");
        // 仅行间换行；末行不额外推进光标，避免整屏滚动残留
        if (ty + 1 < rows) out.push_back('\n');
    }
}

// 按源帧原始尺寸输出（dump / 单帧预览用）
inline void compose_frame(const Movie& m, uint32_t idx,
                          std::string& out, bool truecolor) {
    compose_frame(m, idx, out, truecolor, m.width, m.height);
}

}  // namespace ba
