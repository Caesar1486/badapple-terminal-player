// player.hpp — 节拍器、播放循环、RAII 光标与信号处理
#pragma once
#include <algorithm>
#include <atomic>
#include <chrono>
#include <csignal>
#include <iostream>
#include <string>
#include <thread>
#include <utility>
#include <unistd.h>
#include <sys/ioctl.h>
#include "config.hpp"
#include "movie.hpp"
#include "renderer.hpp"
#include "audio.hpp"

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
    bool truecolor = true;  // true=24 位真彩色；false=256 色兼容模式
    std::string audio_path = kDefaultAudioPath;
};

// RAII：进入隐藏光标，离开（含异常）一定恢复
class CursorGuard {
public:
    CursorGuard()  { std::cout << "\033[?25l"; }
    ~CursorGuard() { std::cout << "\033[?25h" << std::flush; }
    CursorGuard(const CursorGuard&) = delete;
    CursorGuard& operator=(const CursorGuard&) = delete;
};

inline void install_signal_handlers() {
    std::signal(SIGINT, on_signal);
    std::signal(SIGTERM, on_signal);
}

namespace detail {

inline void render_frame(const Movie& m, uint32_t idx,
                        std::string& frame, bool truecolor, int cols, int rows) {
    compose_frame(m, idx, frame, truecolor, cols, rows);
    std::cout << "\033[H" << frame;   // 光标归位后覆盖整帧
    std::cout.flush();
}

// 读取当前终端窗口尺寸；非 TTY 或探测失败返回 {0, 0}
inline std::pair<int, int> terminal_size() {
    struct winsize ws{};
    if (ioctl(STDIN_FILENO, TIOCGWINSZ, &ws) == 0)
        return {ws.ws_col, ws.ws_row};
    return {0, 0};
}

}  // namespace detail

inline void play(const Movie& m, const PlayOptions& opt) {
    using clock = std::chrono::steady_clock;
    const auto dur = std::chrono::microseconds(
        static_cast<int64_t>(1'000'000.0 / opt.fps));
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
    CursorGuard guard;
    std::cout << "\033[2J";   // 开场清屏一次

    // 后台起播内置音频；无后端时静默降级，画面照常对齐时间轴
    AudioPlayer audio;
    if (opt.audio) audio.start(opt.audio_path, opt.loop);

    do {
        const auto start = clock::now();
        for (uint32_t i = 0; !g_stop && i < last; ++i) {
            detail::render_frame(m, i, frame, opt.truecolor, cols, rows);
            // 对齐时间轴 sleep_until：帧间漂移自动补偿，不累积
            std::this_thread::sleep_until(start + dur * (i + 1));
        }
    } while (opt.loop && !g_stop);

    audio.stop();
}

}  // namespace ba
