// menu.hpp — 启动时选择帧率的交互菜单
#pragma once
#include <sys/ioctl.h>
#include <termios.h>
#include <unistd.h>
#include <cstdio>
#include <cstdint>
#include <iostream>
#include <string>
#include <vector>
#include "config.hpp"
#include "player.hpp"

namespace ba {
namespace detail {

// 进入原始模式，析构时一定恢复终端属性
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

// 菜单：30 / 60 两档，方向键或数字选择，回车开始。
// 返回值 <= 0 表示用户取消；非 TTY（管道、脚本）直接返回 fallback。
inline double choose_fps(double fallback, std::uint32_t total_frames = 0) {
    if (!isatty(STDIN_FILENO) || !isatty(STDOUT_FILENO)) return fallback;

    struct Item { double fps; const char* speed; std::string len; };
    // 时长按实际帧数算，换数据不用再改这里
    auto mmss = [&](double sec) {
        int t = static_cast<int>(sec + 0.5);
        char buf[16];
        std::snprintf(buf, sizeof(buf), "%d:%02d", t / 60, t % 60);
        return std::string(buf);
    };
    const double n = static_cast<double>(total_frames);
    const Item kItems[] = {
        {30.0, "原速",   mmss(n / 30.0)},
        {60.0, "2 倍速", mmss(n / 60.0)},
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
        out += "\033[2;37m" + center_in("终端字符动画 · 两档帧率", cols) + "\033[0m";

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
        out += "\033[2;37m" + center_in("↑ ↓ 选择    回车开始    1–2 直选    Q 退出", cols) + "\033[0m";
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
