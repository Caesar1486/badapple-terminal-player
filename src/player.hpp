// player.hpp — 节拍器、播放循环、RAII 光标与信号处理
#pragma once
#include <algorithm>
#include <atomic>
#include <chrono>
#include <csignal>
#include <iostream>
#include <string>
#include <thread>
#include <vector>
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
