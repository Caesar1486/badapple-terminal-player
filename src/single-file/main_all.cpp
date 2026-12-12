// Bad Apple!! 终端字符动画播放器（C++17，零第三方依赖）
// 合并单文件版：由 config/movie/renderer/audio/player/args/main 平铺，供图形化 IDE 直接编译。
#include <cstdint>
#include <string>
#include <fstream>
#include <ios>
#include <stdexcept>
#include <vector>
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <sys/stat.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <chrono>
#include <thread>
#include <iostream>
#include <signal.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>
#include <atomic>
#include <csignal>
#include <utility>
#include <sys/ioctl.h>
#include <termios.h>

// ===== config.hpp =====
// config.hpp — 集中默认值、常量与退出码

namespace ba {

// 默认路径（相对项目根目录）
inline constexpr const char* kDefaultDataPath  = "data/frames.bin";
inline constexpr const char* kDefaultAudioPath = "assets/audio.wav";

// 播放结束后的致谢画面（--outro 可覆盖，--no-outro 关闭）
inline constexpr const char* kDefaultOutro =
    "Bad Apple!!\n"
    "感谢大家的观看\n"
    "\n"
    "导演  忧渊\n"
    "编剧  忧渊\n"
    "主演  忧渊\n"
    "剪辑  忧渊\n"
    "配乐  忧渊\n"
    "后期  忧渊\n"
    "\n"
    "GitHub  github.com/Caesar1486/badapple-terminal-player";

// 致谢画面停留秒数
inline constexpr int kOutroSeconds = 5;

// 播放参数边界
inline constexpr double kDefaultFps = 30.0;
inline constexpr int    kMaxFps     = 240;

// 进程退出码
inline constexpr int EXIT_OK   = 0;
inline constexpr int EXIT_FAIL = 1;

}  // namespace ba

// ===== movie.hpp =====
// movie.hpp — 帧数据结构与加载校验（零依赖，header-only）

namespace ba {

struct Movie {
    uint16_t width = 0;
    uint16_t height = 0;
    uint32_t frames = 0;
    uint16_t version = 0;
    std::vector<std::vector<uint8_t>> packed;  // 每帧原始字节（v2: 256 色索引流）
};

namespace detail {

inline uint16_t le16(const uint8_t* p) {
    return static_cast<uint16_t>(p[0]) | static_cast<uint16_t>(p[1] << 8);
}
inline uint32_t le32(const uint8_t* p) {
    return static_cast<uint32_t>(p[0])        |
           static_cast<uint32_t>(p[1] << 8)  |
           static_cast<uint32_t>(p[2] << 16) |
           static_cast<uint32_t>(p[3] << 24);
}

inline void read_or_throw(std::ifstream& f, void* dst, std::streamsize n,
                          const std::string& what) {
    f.read(static_cast<char*>(dst), n);
    if (f.gcount() != n) throw std::runtime_error("读取失败: " + what);
}

}  // namespace detail

// 加载并校验帧数据；任何不完整/损坏都抛 runtime_error
inline Movie load_movie(const std::string& path) {
    std::ifstream fin(path, std::ios::binary);
    if (!fin) throw std::runtime_error("无法打开数据文件: " + path);

    char magic[4];
    detail::read_or_throw(fin, magic, 4, "魔数");
    if (std::string(magic, 4) != "BADP")
        throw std::runtime_error("帧数据格式错误（魔数不符）");

    uint8_t hdr[10];
    detail::read_or_throw(fin, hdr, sizeof(hdr), "帧头");
    const uint16_t version = detail::le16(hdr);
    const uint16_t width   = detail::le16(hdr + 2);
    const uint16_t height  = detail::le16(hdr + 4);
    const uint32_t count   = detail::le32(hdr + 6);

    if (version != 2)
        throw std::runtime_error("不支持的数据版本: " + std::to_string(version) +
                                 "（请使用新版 tools/ 重新生成 v2 帧数据）");
    if (width == 0 || height == 0 || count == 0)
        throw std::runtime_error("帧头字段非法");

    Movie m;
    m.width = width;
    m.height = height;
    m.frames = count;
    m.version = version;

    const size_t bpf = static_cast<size_t>(width) * height;  // v2: 1 byte/像素
    m.packed.reserve(count);
    for (uint32_t i = 0; i < count; ++i) {
        std::vector<uint8_t> buf(bpf);
        detail::read_or_throw(fin, buf.data(), bpf,
                              "第 " + std::to_string(i + 1) + " 帧");
        m.packed.push_back(std::move(buf));
    }
    return m;
}

}  // namespace ba

// ===== renderer.hpp =====
// renderer.hpp — 伪彩色帧解包、字符分级与 ANSI 拼接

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

// ===== audio.hpp =====
// audio.hpp — 后台音频播放（探测可用后端，失败则静默降级）

namespace ba {

class AudioPlayer {
public:
    AudioPlayer() = default;
    ~AudioPlayer() { stop(); }

    AudioPlayer(const AudioPlayer&) = delete;
    AudioPlayer& operator=(const AudioPlayer&) = delete;

    // 探测可用后端并后台播放 wav；loop=true 时音轨循环
    // 返回 false 表示无可用后端/文件缺失（画面照常）
    bool start(const std::string& wav, bool loop = false, double speed = 1.0) {
        {
            std::ifstream probe(wav, std::ios::binary);
            if (!probe) {
                std::cerr << "⚠️ 音频文件缺失，将静音播放: " << wav << "\n";
                return false;
            }
        }
        const std::vector<std::string> argv = pick_backend(wav, loop, speed);
        if (argv.empty()) {
            std::cerr << "⚠️ 未找到可用音频后端，将静音播放"
                         "（Android/Termux 下执行 pkg install mpv 即可出声）\n";
            return false;
        }

        pid_ = fork();
        ipc_ = socket_path(static_cast<long>(::getpid()));
        if (pid_ < 0) return false;
        if (pid_ == 0) {
            // 子进程：直接 exec，不经 shell，路径无需转义
            std::vector<char*> raw;
            raw.reserve(argv.size() + 1);
            for (const std::string& s : argv) raw.push_back(const_cast<char*>(s.c_str()));
            raw.push_back(nullptr);
            execvp(raw[0], raw.data());
            _exit(127);
        }
        return true;
    }

    // 等音频真正出声再放画面：mpv 起播有 0.2~1 秒延迟，
    // 不等的话画面先跑、音乐随后追上来，开头就对不上。
    // 走 mpv 的 IPC 查询 time-pos，超过 timeout_ms 仍未出声则放弃等待。
    bool wait_playing(int timeout_ms = 2500) {
        if (pid_ <= 0 || ipc_.empty()) return false;
        auto deadline = std::chrono::steady_clock::now() +
                        std::chrono::milliseconds(timeout_ms);
        while (std::chrono::steady_clock::now() < deadline) {
            if (pos_ > 0.0) return true;
            pos_ = query_pos();
            if (pos_ <= 0.0) std::this_thread::sleep_for(std::chrono::milliseconds(60));
        }
        return pos_ > 0.0;
    }

    void stop() {
        if (pid_ > 0) {
            kill(pid_, SIGTERM);
            // 非阻塞回收：短暂等待后仍未退出就强制结束，避免卡死在这里
            for (int t = 0; t < 20; ++t) {
                if (waitpid(pid_, nullptr, WNOHANG) == pid_) break;
                std::this_thread::sleep_for(std::chrono::milliseconds(20));
            }
            if (waitpid(pid_, nullptr, WNOHANG) != pid_) kill(pid_, SIGKILL);
            pid_ = -1;
        }
        if (!ipc_.empty()) {
            ::unlink(ipc_.c_str());
            ipc_.clear();
        }
    }

private:
    pid_t pid_ = -1;
    std::string ipc_;   // mpv IPC 套接字路径
    double pos_ = 0.0;  // 最近一次查到的播放位置（秒）

    // 套接字放在临时目录，路径长度受 unix socket 限制
    static std::string socket_path(long id) {
        std::string dir;
        const char* t = std::getenv("TMPDIR");
        if (t != nullptr && *t != '\0') dir = t;
        if (dir.empty()) dir = "/tmp";
        if (dir.size() > 60) dir = dir.substr(0, 60);
        return dir + "/ba-" + std::to_string(id) + ".sock";
    }

    // 发一条 get_property 查询播放位置，失败返回 0
    double query_pos() {
        const int fd = ::socket(AF_UNIX, SOCK_STREAM, 0);
        if (fd < 0) return 0.0;
        struct sockaddr_un addr{};
        addr.sun_family = AF_UNIX;
        if (ipc_.size() >= sizeof(addr.sun_path)) { ::close(fd); return 0.0; }
        std::snprintf(addr.sun_path, sizeof(addr.sun_path), "%s", ipc_.c_str());
        if (::connect(fd, reinterpret_cast<struct sockaddr*>(&addr), sizeof(addr)) != 0) {
            ::close(fd);
            return 0.0;
        }
        const std::string req = "{\"command\":[\"get_property\",\"time-pos\"]}\n";
        if (::write(fd, req.data(), req.size()) <= 0) { ::close(fd); return 0.0; }
        char buf[512] = {0};
        double pos = 0.0;
        if (::read(fd, buf, sizeof(buf) - 1) > 0) {
            const std::string r(buf);
            const size_t k = r.find("\"data\"");
            if (k != std::string::npos) {
                size_t p = r.find_first_of("-0123456789.", k + 6);
                if (p != std::string::npos) {
                    try { pos = std::stod(r.substr(p)); } catch (...) { pos = 0.0; }
                }
            }
        }
        ::close(fd);
        return pos;
    }

    static bool command_exists(const char* cmd) {
        std::string p = "command -v ";
        p += cmd;
        p += " >/dev/null 2>&1";
        return std::system(p.c_str()) == 0;
    }

    // Termux 环境：PREFIX 指向 com.termux 私有目录
    static bool on_termux() {
        const char* p = std::getenv("PREFIX");
        return p != nullptr && std::string(p).find("com.termux") != std::string::npos;
    }

    static bool is_wav(const std::string& p) {
        return p.size() > 4 && p.compare(p.size() - 4, 4, ".wav") == 0;
    }

    // aplay 只认 WAV，且只在系统真的暴露声卡时才有意义（Termux 里通常没有）
    static bool aplay_usable() {
        if (!command_exists("aplay")) return false;
        return std::system("aplay -l 2>/dev/null | grep -q '^card'") == 0;
    }

    static std::vector<std::string> mpv_args(const std::string& wav, bool opensles,
                                             bool loop, double speed) {
        std::vector<std::string> a{"mpv", "--no-config", "--really-quiet", "--no-video"};
        a.emplace_back("--input-ipc-server=" + socket_path(static_cast<long>(::getpid())));
        if (opensles) a.emplace_back("--ao=opensles");
        if (loop) a.emplace_back("--loop-file=inf");
        // 帧率与源帧率不一致时同步变速音轨，保证音画同时结束
        if (speed > 0.0 && (speed < 0.995 || speed > 1.005)) {
            char buf[64];
            std::snprintf(buf, sizeof(buf), "--speed=%.4f", speed);
            a.emplace_back(buf);
            a.emplace_back("--audio-pitch-correction=no");
        }
        a.push_back(wav);
        return a;
    }

    static std::vector<std::string> pick_backend(const std::string& wav, bool loop,
                                                 double speed) {
        const bool has_mpv = command_exists("mpv");
        const bool has_ffplay = command_exists("ffplay");
        const bool has_aplay = aplay_usable() && is_wav(wav);

        if (on_termux()) {
            // mpv 的 OpenSL ES 输出是 Termux 里唯一稳定的出声路径
            if (has_mpv) return mpv_args(wav, true, loop, speed);
            if (command_exists("termux-media-player")) {
                return {"termux-media-player", "play", wav};
            }
            if (has_ffplay) {
                return {"ffplay", "-nodisp", "-autoexit", "-loglevel", "quiet", wav};
            }
            if (has_aplay) return {"aplay", "-q", wav};
        } else {
            if (has_aplay) return {"aplay", "-q", wav};
            if (has_ffplay) {
                return {"ffplay", "-nodisp", "-autoexit", "-loglevel", "quiet", wav};
            }
            if (has_mpv) return mpv_args(wav, false, loop, speed);
        }
        return {};
    }
};

// 是否为普通文件
inline bool file_exists(const std::string& p) {
    struct stat st{};
    return ::stat(p.c_str(), &st) == 0 && S_ISREG(st.st_mode);
}

inline std::string dir_of(const std::string& p) {
    const size_t k = p.find_last_of('/');
    return k == std::string::npos ? std::string() : p.substr(0, k + 1);
}

inline std::string base_of(const std::string& p) {
    const size_t k = p.find_last_of('/');
    return k == std::string::npos ? p : p.substr(k + 1);
}

// 按帧率挑选匹配音轨：assets/audio_60.mp3 / audio_120.mp3 ... 找不到就用默认音轨
inline std::string pick_audio_for_fps(const std::string& base, double fps) {
    if (base_of(base) != "audio.wav" || fps <= 0.0) return base;
    const std::string dir = dir_of(base);
    const std::string key = std::to_string(static_cast<int>(std::lround(fps)));
    static const char* kExt[] = {".mp3", ".wav", ".ogg", ".m4a"};
    for (const char* e : kExt) {
        const std::string cand = dir + "audio_" + key + e;
        if (file_exists(cand)) return cand;
    }
    return base;
}

// 读取 PCM WAV 时长（秒）；解析失败返回 0
inline double wav_duration(const std::string& path) {
    std::ifstream f(path, std::ios::binary);
    if (!f) return 0.0;
    char hdr[12];
    if (!f.read(hdr, 12)) return 0.0;
    if (std::string(hdr, 4) != "RIFF" || std::string(hdr + 8, 4) != "WAVE") return 0.0;
    uint32_t byte_rate = 0;
    uint32_t data_size = 0;
    while (f) {
        char ck[8];
        if (!f.read(ck, 8)) break;
        const std::string id(ck, 4);
        const uint32_t sz = static_cast<uint8_t>(ck[4]) |
                            (static_cast<uint32_t>(static_cast<uint8_t>(ck[5])) << 8) |
                            (static_cast<uint32_t>(static_cast<uint8_t>(ck[6])) << 16) |
                            (static_cast<uint32_t>(static_cast<uint8_t>(ck[7])) << 24);
        if (id == "fmt ") {
            std::vector<char> fmt(sz);
            if (!f.read(fmt.data(), static_cast<std::streamsize>(sz))) break;
            if (sz >= 16) {
                byte_rate = static_cast<uint8_t>(fmt[8]) |
                            (static_cast<uint32_t>(static_cast<uint8_t>(fmt[9])) << 8) |
                            (static_cast<uint32_t>(static_cast<uint8_t>(fmt[10])) << 16) |
                            (static_cast<uint32_t>(static_cast<uint8_t>(fmt[11])) << 24);
            }
        } else if (id == "data") {
            data_size = sz;
            break;
        } else {
            f.seekg(static_cast<std::streamoff>(sz), std::ios::cur);
        }
        if (sz % 2) f.seekg(1, std::ios::cur);
    }
    if (byte_rate == 0 || data_size == 0) return 0.0;
    return static_cast<double>(data_size) / byte_rate;
}

}  // namespace ba

// ===== player.hpp =====
// player.hpp — 节拍器、播放循环、RAII 光标与信号处理

namespace ba {

namespace {
std::atomic<bool> g_stop{false};
void on_signal(int) { g_stop.store(true); }
}  // namespace

struct PlayOptions {
    uint32_t limit = 0;     // 0 = 全片
    bool loop = false;
    double fps = kDefaultFps;
    bool audio = true;
    bool sync = true;   // 等音轨真正出声再起画面
    bool truecolor = true;  // true=24 位真彩色；false=256 色兼容模式
    std::string audio_path = kDefaultAudioPath;
    bool outro = true;                       // 播完显示致谢画面
    std::string outro_text = kDefaultOutro;
};

namespace detail {

// UTF-8 显示宽度：ASCII 占 1 列，其余（中文等）按 2 列计
inline int text_width(const std::string& s) {
    int w = 0;
    for (size_t i = 0; i < s.size();) {
        const unsigned char c = static_cast<unsigned char>(s[i]);
        int len = 1;
        if (c >= 0xF0) len = 4;
        else if (c >= 0xE0) len = 3;
        else if (c >= 0xC0) len = 2;
        w += (len == 1) ? 1 : 2;
        i += static_cast<size_t>(len);
    }
    return w;
}

// 按显示宽度截断，避免超宽行在窄终端里折行
inline std::string truncate_width(const std::string& s, int max_cols) {
    std::string out;
    int w = 0;
    for (size_t i = 0; i < s.size();) {
        const unsigned char c = static_cast<unsigned char>(s[i]);
        int len = 1;
        if (c >= 0xF0) len = 4;
        else if (c >= 0xE0) len = 3;
        else if (c >= 0xC0) len = 2;
        const int cw = (len == 1) ? 1 : 2;
        if (w + cw > max_cols) break;
        out.append(s, i, static_cast<size_t>(len));
        w += cw;
        i += static_cast<size_t>(len);
    }
    return out;
}

// 清屏后居中打印致谢文本：整屏清除 + 光标绝对定位，避免残影和滚屏
inline void print_outro(const std::string& text, int cols, int rows) {
    std::vector<std::string> lines;
    size_t p = 0;
    while (true) {
        const size_t q = text.find('\n', p);
        lines.push_back(text.substr(p, q == std::string::npos ? std::string::npos : q - p));
        if (q == std::string::npos) break;
        p = q + 1;
    }
    if (cols <= 0) cols = 80;
    if (rows <= 0) rows = 24;

    std::cout << "\033[0m\033[H\033[2J\033[3J";   // 清屏 + 清回滚缓冲
    int top = rows / 3;                              // 略高于正中，窄屏也稳
    if (top > 10) top = 10;                          // 封顶，虚报高度时也看得见
    if (top < 1) top = 1;
    if (top + static_cast<int>(lines.size()) > rows) top = 1;
    for (size_t i = 0; i < lines.size(); ++i) {
        const std::string line = truncate_width(lines[i], cols);
        int pad = (cols - text_width(line)) / 2;
        if (pad < 0) pad = 0;
        std::cout << "\033[" << (top + static_cast<int>(i)) << ';' << (pad + 1) << 'H' << line;
    }
    std::cout << std::flush;
}

}  // namespace detail

// RAII：进入隐藏光标，离开（含异常）一定恢复
class CursorGuard {
public:
    CursorGuard()  { std::cout << "\033[?25l"; }
    ~CursorGuard() { std::cout << "\033[?25l" << std::flush; }
    CursorGuard(const CursorGuard&) = delete;
    CursorGuard& operator=(const CursorGuard&) = delete;
};

inline void on_fault(int sig) {
    std::signal(sig, SIG_DFL);
    auto ewrite = [](const void* b, size_t n) { ssize_t r = ::write(2, b, n); (void)r; };
    const char head[] = "\n程序异常退出（信号 ";
    ewrite(head, sizeof(head) - 1);
    char n = static_cast<char>('0' + sig);
    ewrite(&n, 1);
    const char tail[] = "），素材与配置未丢失\n";
    ewrite(tail, sizeof(tail) - 1);
    std::raise(sig);   // 交还默认终止行为，避免二次崩溃
}

inline void install_signal_handlers() {
    std::signal(SIGINT, on_signal);
    std::signal(SIGTERM, on_signal);
    std::signal(SIGSEGV, on_fault);
    std::signal(SIGBUS, on_fault);
    std::signal(SIGILL, on_fault);
}

namespace detail {

inline void render_frame(const Movie& m, uint32_t idx, FrameCache& cache,
                        std::string& frame, bool truecolor, int cols, int rows) {
    if (idx >= m.frames) return;
    render_frame_delta(m, idx, cache, frame, truecolor, cols, rows);
    std::cout << frame;   // 只含变化段，各自带光标定位
    std::cout.flush();
}

// 读取当前终端窗口尺寸；非 TTY 或探测失败返回 {0, 0}
inline std::pair<int, int> terminal_size() {
    struct winsize ws{};
    if (ioctl(STDOUT_FILENO, TIOCGWINSZ, &ws) == 0 && ws.ws_col > 0 && ws.ws_row > 0)
        return {ws.ws_col, ws.ws_row};
    if (ioctl(STDIN_FILENO, TIOCGWINSZ, &ws) == 0 && ws.ws_col > 0 && ws.ws_row > 0)
        return {ws.ws_col, ws.ws_row};
    return {0, 0};
}

}  // namespace detail

inline void play(const Movie& m, const PlayOptions& opt) {
    using clock = std::chrono::steady_clock;
    const uint32_t last = opt.limit ? std::min(opt.limit, m.frames) : m.frames;

    // 探测终端网格；探测不到时回退到源帧尺寸，渲染层等比缩放适配
    int cols = 0, rows = 0;
    if (isatty(STDIN_FILENO)) {
        const auto c = detail::terminal_size();
        cols = c.first;
        rows = c.second;
    }
    if (cols <= 0 || rows <= 0) {
        cols = static_cast<int>(m.width);
        rows = static_cast<int>(m.height);
    }

    std::string frame;
    FrameCache cache;
    // 帧率越高越省输出：120 帧以上用 8 档颜色，其余 32 档
    cache.color_steps = opt.fps >= 120.0 ? 8 : 32;
    CursorGuard guard;
    std::cout << "\033[0m\033[H\033[2J\033[3J\033[?25l";   // 清屏并隐藏光标

    // 后台起播内置音频；无后端时静默降级，画面照常对齐时间轴
    AudioPlayer audio;
    if (opt.audio) {
        // 优先用该帧率专用的同步音轨；没有时退回默认音轨并同步变速
        const std::string track = pick_audio_for_fps(opt.audio_path, opt.fps);
        double speed = 1.0;
        const double sec = wav_duration(track);
        if (sec > 0.5) {
            const double track_fps = static_cast<double>(m.frames) / sec;
            if (track_fps > 0.1) speed = opt.fps / track_fps;
        }
        std::cerr << "▸ 音轨: " << track << "  变速: " << speed << "\n";
        if (audio.start(track, opt.loop, speed)) {
            // 等到 mpv 真正出声再起画面，开头不会出现「画面先跑、音乐后到」
            if (opt.sync && !audio.wait_playing(2500))
                std::this_thread::sleep_for(std::chrono::milliseconds(250));
        }
    }

    const double frame_sec = 1.0 / opt.fps;
    do {
        const auto t0 = clock::now();
        for (uint32_t i = 0; !g_stop && i < last; ) {
            // 每 30 帧重探一次尺寸：旋转屏幕或键盘收起后画面跟着重排
            if (i % 30 == 0 && isatty(STDIN_FILENO)) {
                const auto c = detail::terminal_size();
                if (c.first > 0 && c.second > 0) { cols = c.first; rows = c.second; }
            }
            // 以音频起播为基准时钟：渲染跟不上时丢帧追平，不让画面拖在音频后面
            const double elapsed = std::chrono::duration<double>(clock::now() - t0).count();
            const uint32_t expect = std::min(last, static_cast<uint32_t>(elapsed * opt.fps));
            if (expect > i) i = expect;
            detail::render_frame(m, i, cache, frame, opt.truecolor, cols, rows);
            ++i;
            std::this_thread::sleep_until(
                t0 + std::chrono::duration<double>(i * frame_sec));
        }
    } while (opt.loop && !g_stop);

    audio.stop();

    // 播完一遍：显示致谢画面并停留，循环播放时不显示
    if (opt.outro && !opt.loop && !g_stop) {
        detail::print_outro(opt.outro_text, cols, rows);
        // 停留期间可按 Ctrl+C 提前走
        for (int t = 0; t < kOutroSeconds * 10 && !g_stop; ++t)
            std::this_thread::sleep_for(std::chrono::milliseconds(100));
        std::cout << "\033[" << rows << ";1H\033[?25l" << std::flush;   // 光标落到底部并保持隐藏
    }
}

}  // namespace ba

// ===== menu.hpp =====
// menu.hpp — 启动时选择帧率的交互菜单

namespace ba {
namespace detail {

// 进入原始模式，析构时一定还原终端属性
class RawMode {
public:
    RawMode() {
        if (tcgetattr(STDIN_FILENO, &old_) == 0) {
            struct termios raw = old_;
            cfmakeraw(&raw);
            raw.c_oflag |= OPOST;   // 保留输出换行处理
            if (tcsetattr(STDIN_FILENO, TCSANOW, &raw) == 0) active_ = true;
        }
    }
    ~RawMode() { if (active_) tcsetattr(STDIN_FILENO, TCSANOW, &old_); }
    RawMode(const RawMode&) = delete;
    RawMode& operator=(const RawMode&) = delete;

private:
    struct termios old_{};
    bool active_ = false;
};

inline int read_byte() {
    unsigned char c = 0;
    return ::read(STDIN_FILENO, &c, 1) == 1 ? static_cast<int>(c) : -1;
}

// 按显示宽度右侧补齐空格
inline std::string pad_right(const std::string& s, int w) {
    int cur = text_width(s);
    if (cur >= w) return s;
    return s + std::string(static_cast<size_t>(w - cur), ' ');
}

inline std::string center_in(const std::string& text, int cols) {
    const int w = text_width(text);
    int pad = (cols - w) / 2;
    if (pad < 1) pad = 1;
    return std::string(static_cast<size_t>(pad), ' ') + text;
}

// 菜单：30 / 60 / 120 / 240 四档，方向键或数字选择，回车开始。
// 返回值 <= 0 表示用户取消；非 TTY（管道、脚本）直接返回 fallback。
inline double choose_fps(double fallback) {
    if (!isatty(STDIN_FILENO) || !isatty(STDOUT_FILENO)) return fallback;

    struct Item { double fps; const char* speed; const char* len; };
    static const Item kItems[] = {
        {30.0,  "原速",   "1:39"},
        {60.0,  "2 倍速", "0:49"},
        {120.0, "4 倍速", "0:25"},
        {240.0, "8 倍速", "0:12"},
    };
    constexpr int kN = static_cast<int>(sizeof(kItems) / sizeof(kItems[0]));

    int cols = 0, rows = 0;
    {
        const auto s = terminal_size();
        cols = s.first;
        rows = s.second;
    }
    if (cols <= 0) cols = 80;
    if (rows <= 0) rows = 24;

    RawMode raw;
    int sel = 0;

    auto row_text = [&](int i) {
        const std::string idx = std::to_string(i + 1);
        const std::string fps = std::to_string(static_cast<int>(kItems[i].fps));
        return pad_right("  " + idx, 4) + pad_right(fps + " 帧", 8)
             + pad_right(kItems[i].speed, 7) + kItems[i].len;
    };

    auto draw = [&]() {
        std::string out = "\033[0m\033[H\033[2J\033[3J\033[?25l";
        int top = rows / 4;
        if (top < 2) top = 2;
        if (top > 6) top = 6;

        // 标题与副标题
        out += "\033[" + std::to_string(top) + ";1H";
        out += "\033[1;37m" + center_in("Bad Apple!!", cols) + "\033[0m";
        out += "\033[" + std::to_string(top + 1) + ";1H";
        out += "\033[2;37m" + center_in("终端字符动画 · 四档帧率", cols) + "\033[0m";

        // 选项行
        for (int i = 0; i < kN; ++i) {
            out += "\033[" + std::to_string(top + 3 + i) + ";1H";
            if (i == sel) {
                out += "\033[1;36m▸\033[0m " + center_in(row_text(i), cols);
            } else {
                out += "\033[2;37m  " + center_in(row_text(i), cols) + "\033[0m";
            }
        }

        // 底部提示
        out += "\033[" + std::to_string(top + 8) + ";1H";
        out += "\033[2;37m" + center_in("↑ ↓ 选择    回车开始    1–4 直选    Q 退出", cols) + "\033[0m";
        std::cout << out << std::flush;
    };

    draw();
    while (true) {
        const int c = read_byte();
        if (c < 0) return fallback;
        if (c == '\r' || c == '\n') break;
        if (c == 'q' || c == 'Q' || c == 3) {   // q 或 Ctrl+C 退出
            std::cout << "\033[0m\033[H\033[2J\033[3J\033[?25l" << std::flush;
            return 0.0;
        }
        if (c >= '1' && c <= '0' + kN) { sel = c - '1'; break; }
        if (c == 'k') sel = (sel + kN - 1) % kN;
        else if (c == 'j') sel = (sel + 1) % kN;
        else if (c == 27) {
            const int a = read_byte();
            if (a != '[') continue;
            const int b = read_byte();
            if (b == 'A') sel = (sel + kN - 1) % kN;
            else if (b == 'B') sel = (sel + 1) % kN;
        }
        draw();
    }
    std::cout << "\033[0m\033[H\033[2J\033[3J\033[?25l" << std::flush;
    return kItems[sel].fps;
}

}  // namespace detail
}  // namespace ba

// ===== args.hpp =====
// args.hpp — 命令行参数解析与校验

namespace ba {

struct Args {
    std::string data = kDefaultDataPath;
    std::string mode = "play";   // play | info | dump | help
    uint32_t number = 0;
    bool fps_set = false;   // 命令行是否指定了帧率
    PlayOptions opt;
};

namespace detail {

// 数值解析兜底：非法输入给出明确报错，不把标准异常抛到上层
inline uint32_t parse_u32(const std::string& s, const char* name) {
    try {
        return static_cast<uint32_t>(std::stoul(s));
    } catch (...) {
        throw std::runtime_error(std::string("参数不是有效数字: ") + name);
    }
}

// 把字面量 \n 还原成换行，方便命令行里写多行致谢
inline std::string unescape(const std::string& s) {
    std::string out;
    for (size_t i = 0; i < s.size(); ++i) {
        if (s[i] == '\\' && i + 1 < s.size() && s[i + 1] == 'n') { out += '\n'; ++i; }
        else out += s[i];
    }
    return out;
}

inline double parse_fps(const std::string& s) {
    try {
        return std::stod(s);
    } catch (...) {
        throw std::runtime_error("参数不是有效数字: fps");
    }
}

}  // namespace detail

inline Args parse_args(int argc, char** argv) {
    Args a;
    for (int i = 1; i < argc; ++i) {
        std::string k = argv[i];
        auto need = [&](const char* name) -> std::string {
            if (i + 1 >= argc) throw std::runtime_error(std::string("缺少参数: ") + name);
            return argv[++i];
        };

        if (k == "--data")          a.data = need("data");
        else if (k == "--limit")    a.opt.limit = detail::parse_u32(need("limit"), "limit");
        else if (k == "--loop")     a.opt.loop = true;
        else if (k == "--fps")    { a.opt.fps = detail::parse_fps(need("fps")); a.fps_set = true; }
        else if (k == "--no-audio") a.opt.audio = false;
        else if (k == "--no-sync")  a.opt.sync = false;
        else if (k == "--audio")    a.opt.audio_path = need("audio");
        else if (k == "--outro")    a.opt.outro_text = detail::unescape(need("outro"));
        else if (k == "--no-outro") a.opt.outro = false;
        else if (k == "--color") {
            std::string mode = need("color");
            if (mode == "true" || mode == "truecolor" || mode == "24bit")
                a.opt.truecolor = true;
            else if (mode == "256" || mode == "ansi256")
                a.opt.truecolor = false;
            else throw std::runtime_error("color 可选: true / 256");
        }
        else if (k == "--dump")  { a.mode = "dump"; a.number = detail::parse_u32(need("dump"), "dump"); }
        else if (k == "--info")  a.mode = "info";
        else if (k == "--help" || k == "-h") a.mode = "help";
        else throw std::runtime_error("未知参数: " + k);
    }

    if (a.opt.fps <= 0 || a.opt.fps > kMaxFps)
        throw std::runtime_error("fps 需在 0.." + std::to_string(kMaxFps) + " 之间");
    return a;
}

}  // namespace ba

// ===== main.cpp =====
// Bad Apple!! 终端字符动画播放器（C++17，零第三方依赖）

namespace {

void print_help() {
    std::cout <<
        "Bad Apple!! 终端字符动画播放器\n"
        "用法: badapple [选项]\n"
        "  --data 路径      帧数据文件 (默认 data/frames.bin)\n"
        "  --fps 数值       播放帧率 (默认弹菜单选择 30/60/120/240)\n"
        "  --limit N        只播放前 N 帧\n"
        "  --loop           循环播放\n"
        "  --dump 帧号     打印第 N 帧字符画后退出\n"
        "  --info           打印帧数与尺寸\n"
        "  --no-audio       关闭内置音频，只播放画面\n"
        "  --audio 路径     指定其他音频文件\n"
        "  --color true     真彩色(默认) / 256 兼容模式\n"
        "  --outro 文本     自定义结尾致谢（用 \\n 表示换行）\n"
        "  --no-outro       播完不显示致谢画面\n"
        "  --help           帮助\n";
}

void dump_frame(const ba::Movie& m, uint32_t number, bool truecolor) {
    if (number < 1 || number > m.frames)
        throw std::runtime_error("帧号超出范围 1.." + std::to_string(m.frames));
    std::string frame;
    ba::compose_frame(m, number - 1, frame, truecolor);
    std::cout << frame;
}

}  // namespace

int main(int argc, char** argv) {
    try {
        ba::Args args = ba::parse_args(argc, argv);

        if (args.mode == "help") { print_help(); return ba::EXIT_OK; }

        ba::Movie movie = ba::load_movie(args.data);

        if (args.mode == "info") {
            std::cout << "帧数: " << movie.frames
                      << "  尺寸: " << movie.width << "x" << movie.height << "\n";
            return ba::EXIT_OK;
        }
        if (args.mode == "dump") {
            dump_frame(movie, args.number, args.opt.truecolor);
            return ba::EXIT_OK;
        }

        ba::install_signal_handlers();

        // 没有在命令行指定帧率时，先让用户选一档，选了就直接用对应的音轨
        if (!args.fps_set) {
            const double picked = ba::detail::choose_fps(args.opt.fps);
            if (picked <= 0) return ba::EXIT_OK;
            args.opt.fps = picked;
        }

        ba::play(movie, args.opt);
        return ba::EXIT_OK;
    } catch (const std::exception& e) {
        std::cerr << "❌ " << e.what() << "\n";
        return ba::EXIT_FAIL;
    }
}
