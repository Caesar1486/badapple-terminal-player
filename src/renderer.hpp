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

// 目标格（视图内局部坐标）覆盖的源像素矩形：按重叠面积加权聚合亮度。
// 非整数缩放时边缘像素只计入其真实覆盖面积，避免整像素计入带来的边缘偏差；
// 1:1 时每格权重为 1，结果等于源像素，不引入额外损耗。
inline uint8_t sample_luma(const uint8_t* packed, int w, int h,
                           int lx, int ly, int sw, int sh) noexcept {
    const double sx0 = static_cast<double>(lx) * w / sw;
    const double sx1 = static_cast<double>(lx + 1) * w / sw;
    const double sy0 = static_cast<double>(ly) * h / sh;
    const double sy1 = static_cast<double>(ly + 1) * h / sh;
    int x0 = std::max(0, static_cast<int>(std::floor(sx0)));
    int x1 = std::min(w - 1, static_cast<int>(std::ceil(sx1)) - 1);
    int y0 = std::max(0, static_cast<int>(std::floor(sy0)));
    int y1 = std::min(h - 1, static_cast<int>(std::ceil(sy1)) - 1);
    if (x1 < x0) x1 = x0;
    if (y1 < y0) y1 = y0;

    double sum = 0.0;
    double wt = 0.0;
    for (int y = y0; y <= y1; ++y) {
        const double wy = std::min(sy1, static_cast<double>(y + 1)) -
                          std::max(sy0, static_cast<double>(y));
        const uint8_t* row = packed + y * w;
        for (int x = x0; x <= x1; ++x) {
            const double wx = std::min(sx1, static_cast<double>(x + 1)) -
                              std::max(sx0, static_cast<double>(x));
            const double a = wx * wy;
            sum += row[x] * a;
            wt += a;
        }
    }
    if (wt <= 0.0) return 0;
    const double v = sum / wt;
    return static_cast<uint8_t>(v < 0 ? 0 : v > 255 ? 255 : std::round(v));
}


// 计算渲染网格：返回 {sw, sh, x0, y0}
struct Grid { int sw, sh, x0, y0; };

inline Grid fit_grid(const Movie& m, int cols, int rows) {
    const int w = m.width, h = m.height;
    int sw, sh;
    if (cols >= w && rows >= h) {
        sw = w; sh = h;
    } else {
        const double scale = std::min(static_cast<double>(cols) / w,
                                      static_cast<double>(rows) / h);
        sw = std::max(1, static_cast<int>(std::round(w * scale)));
        sh = std::max(1, static_cast<int>(std::round(h * scale)));
        sw = std::min(sw, cols);
        sh = std::min(sh, rows);
    }
    // 终端上报高度可能远大于可见高度，纵向起点封顶，避免画面被推到屏幕外
    int y0 = (rows - sh) / 2;
    const int y_cap = 12;
    if (y0 > y_cap) y0 = y_cap;
    if (y0 + sh > rows) y0 = std::max(0, rows - sh);
    return Grid{sw, sh, (cols - sw) / 2, y0};
}

// 单格字符（带颜色前缀）
inline void emit_cell(uint8_t l, bool truecolor, std::string& out) {
    const auto& c = pseudo_lut()[l];
    if (truecolor) {
        out.append("\033[38;2;");
        out += std::to_string(c[0]); out.push_back(';');
        out += std::to_string(c[1]); out.push_back(';');
        out += std::to_string(c[2]);
    } else {
        const uint8_t gray = static_cast<uint8_t>(232 + l * 23 / 255);
        out.append("\033[38;5;");
        out += std::to_string(gray);
    }
    out.push_back('m');
    out.push_back(shade_char(l));
}

// 把第 idx 帧拼成可直接输出的 ANSI 文本（复用缓冲）。
// 终端网格足够大时按源帧 1:1 居中、不放大；不足时等比缩小、区域聚合平滑。
// truecolor 控制 24 位真彩色 / 256 色索引。
inline void compose_frame(const Movie& m, uint32_t idx,
                          std::string& out, bool truecolor, int cols, int rows) {
    out.clear();
    const auto& packed = m.packed[idx];
    const int w = m.width, h = m.height;
    const auto& lut = pseudo_lut();

    const Grid g = fit_grid(m, cols, rows);
    const int sw = g.sw, sh = g.sh, x0 = g.x0, y0 = g.y0;

    for (int ty = 0; ty < rows; ++ty) {
        for (int tx = 0; tx < cols; ++tx) {
            // 缩放区外留白，不上色，避免背景色块
            if (tx < x0 || tx >= x0 + sw || ty < y0 || ty >= y0 + sh) {
                out.push_back(' ');
                continue;
            }
            const uint8_t l = sample_luma(packed.data(), w, h, tx - x0, ty - y0, sw, sh);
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


// 增量渲染状态：记住上一帧每格亮度与当前已下发的颜色，
// 下一帧只重绘真正变化的格子，颜色没变就复用上次的 SGR。
struct FrameCache {
    std::vector<uint8_t> luma;     // 上一帧每格亮度
    std::size_t cells = 0;         // 缓存容量；为 0 表示还没画过
    int sw = 0, sh = 0, x0 = 0, y0 = 0;
    int color_steps = 32;          // 颜色量化档数，档数越小输出越省
    std::vector<uint8_t> row;      // 单行亮度缓冲，逐帧复用
    uint32_t color = 0xFFFFFFFFu;  // 上次下发的颜色（0xRRGGBB），哨兵表示无

    void reset() { cells = 0; color = 0xFFFFFFFFu; }
};

// 颜色量化档数：亮度先归入若干档再取色，相邻格子亮度差 1 也常落到同色，
// 颜色转义就能整段复用。档数越少输出越省，越多渐变越细。
inline uint32_t lut_color(uint8_t l, int steps) {
    if (steps < 2) {
        const auto& c = pseudo_lut()[l];
        return (static_cast<uint32_t>(c[0]) << 16) |
               (static_cast<uint32_t>(c[1]) << 8) | c[2];
    }
    const int step = 256 / steps;
    int q = (l / step) * step + step / 2;
    if (q > 255) q = 255;
    const auto& c = pseudo_lut()[static_cast<uint8_t>(q)];
    return (static_cast<uint32_t>(c[0]) << 16) |
           (static_cast<uint32_t>(c[1]) << 8) | c[2];
}

// 增量渲染：只输出变化的格子。首帧或网格变化时整帧重画。
// 每行先把亮度算进缓冲区，再和上一帧逐格比对；颜色只在变化时下发，
// 字符本身 1 字节。整帧输出量比全屏重绘小一个量级。
inline void render_frame_delta(const Movie& m, uint32_t idx, FrameCache& cache,
                               std::string& out, bool truecolor, int cols, int rows) {
    out.clear();
    if (cols <= 0 || rows <= 0) return;
    const Grid g = fit_grid(m, cols, rows);
    const std::size_t need = static_cast<std::size_t>(g.sw) * g.sh;

    const bool fresh = cache.cells != need || cache.sw != g.sw || cache.sh != g.sh ||
                       cache.x0 != g.x0 || cache.y0 != g.y0;
    if (fresh) {
        // 网格变化时先清掉旧画面，避免上一轮残留的字符留在屏幕上
        out.append("\033[2J\033[3J");
        cache.luma.assign(need, 0xFF);
        cache.cells = need;
        cache.sw = g.sw; cache.sh = g.sh; cache.x0 = g.x0; cache.y0 = g.y0;
        cache.color = 0xFFFFFFFFu;   // 网格变了，颜色状态失效
    }

    const int w = m.width, h = m.height;
    const auto& packed = m.packed[idx];
    uint32_t cur_color = cache.color;
    cache.row.resize(static_cast<size_t>(g.sw));

    auto push_color = [&](uint8_t v) {
        const uint32_t rgb = lut_color(v, cache.color_steps);
        if (rgb == cur_color) return;
        cur_color = rgb;
        if (truecolor) {
            out.append("\033[38;2;");
            out += std::to_string((rgb >> 16) & 0xFF); out.push_back(';');
            out += std::to_string((rgb >> 8) & 0xFF); out.push_back(';');
            out += std::to_string(rgb & 0xFF);
        } else {
            out.append("\033[38;5;");
            out += std::to_string(232 + v * 23 / 255);
        }
        out.push_back('m');
    };

    for (int ty = 0; ty < g.sh; ++ty) {
        // 一行亮度先算好，比对和输出复用，避免重复采样
        for (int tx = 0; tx < g.sw; ++tx)
            cache.row[static_cast<size_t>(tx)] =
                sample_luma(packed.data(), w, h, tx, ty, g.sw, g.sh);

        const std::size_t base = static_cast<std::size_t>(ty) * g.sw;
        int tx = 0;
        while (tx < g.sw) {
            if (cache.row[static_cast<size_t>(tx)] == cache.luma[base + static_cast<size_t>(tx)]) {
                ++tx;
                continue;
            }
            // 连续变化的格子走一次光标定位，段内逐格输出
            out.append("\033[");
            out += std::to_string(g.y0 + ty + 1);
            out.push_back(';');
            out += std::to_string(g.x0 + tx + 1);
            out.push_back('H');
            while (tx < g.sw) {
                const std::size_t j = base + static_cast<size_t>(tx);
                const uint8_t v = cache.row[static_cast<size_t>(tx)];
                if (v == cache.luma[j]) break;
                push_color(v);
                out.push_back(shade_char(v));
                cache.luma[j] = v;
                ++tx;
            }
        }
    }
    cache.color = cur_color;
}

// 播放用：每行用光标绝对定位输出，不打印换行。
// 终端上报高度可能与可见高度不一致，靠换行填充会滚屏，导致残影与闪烁。
inline void compose_frame_at(const Movie& m, uint32_t idx,
                             std::string& out, bool truecolor, int cols, int rows) {
    out.clear();
    if (cols <= 0 || rows <= 0) return;
    const Grid g = fit_grid(m, cols, rows);
    const int w = m.width, h = m.height;
    const auto& packed = m.packed[idx];
    for (int ty = 0; ty < g.sh; ++ty) {
        out.append("\033[");
        out += std::to_string(g.y0 + ty + 1);
        out.push_back(';');
        out += std::to_string(g.x0 + 1);
        out.push_back('H');
        for (int tx = 0; tx < g.sw; ++tx) {
            emit_cell(sample_luma(packed.data(), w, h, tx, ty, g.sw, g.sh), truecolor, out);
        }
        out.append("\033[0m");
    }
}

// 按源帧原始尺寸输出（dump / 单帧预览用）
inline void compose_frame(const Movie& m, uint32_t idx,
                          std::string& out, bool truecolor) {
    compose_frame(m, idx, out, truecolor, m.width, m.height);
}

}  // namespace ba
