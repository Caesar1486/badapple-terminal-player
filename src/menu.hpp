// menu.hpp — 启动时选择帧率的交互菜单
#pragma once
#include <sys/ioctl.h>
#include <termios.h>
#include <unistd.h>
#include <iostream>
#include <string>
#include <vector>
#include "config.hpp"
#include "player.hpp"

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

inline std::string center_in(const std::string& text, int cols) {
    const int w = text_width(text);
    int pad = (cols - w) / 2;
    if (pad < 1) pad = 1;
    return "\033[" + std::string(pad, ' ').substr(0, static_cast<size_t>(pad - 1)) + text;
}

// 菜单：30 / 60 / 120 三档，方向键或数字选择，回车开始。
// 返回值 <= 0 表示用户取消；非 TTY（管道、脚本）直接返回 fallback。
inline double choose_fps(double fallback) {
    if (!isatty(STDIN_FILENO) || !isatty(STDOUT_FILENO)) return fallback;

    // 一档一行：帧率、倍速、时长。以后加 240 帧只在这里加一行
    struct Item { double fps; const char* speed; const char* len; };
    static const Item kItems[] = {
        {30.0, "原速",   "1 分 39 秒"},
        {60.0, "2 倍速", "49 秒"},
        {120.0, "4 倍速", "25 秒"},
        {240.0, "8 倍速", "12 秒"},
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

    auto draw = [&]() {
        std::string out = "\033[0m\033[H\033[2J\033[3J";
        int top = rows / 4;
        if (top < 2) top = 2;
        if (top > 6) top = 6;

        out += "\033[" + std::to_string(top) + ";1H";
        out += center_in("Bad Apple!!", cols);

        for (int i = 0; i < kN; ++i) {
            const std::string line = std::string("  ") + std::to_string(i + 1) + "   " +
                                     std::to_string(static_cast<int>(kItems[i].fps)) + " 帧   " +
                                     kItems[i].speed + "   " + kItems[i].len + "  ";
            out += "\033[" + std::to_string(top + 3 + i) + ";1H";
            out += center_in("", cols);          // 占位，保持同一缩进
            if (i == sel) out += "\033[1;33m";
            out += (i == sel ? "▸" : " ") + line;
            if (i == sel) out.append("\033[0m");
        }

        out += "\033[" + std::to_string(top + 7) + ";1H";
        out += center_in("↑ ↓ 选择   回车开始   也可直接按 1 / 2 / 3 / 4", cols);
        std::cout << out << std::flush;
    };

    draw();
    while (true) {
        const int c = read_byte();
        if (c < 0) return fallback;
        if (c == '\r' || c == '\n') break;
        if (c == 'q' || c == 'Q' || c == 3) {   // q 或 Ctrl+C 退出
            std::cout << "\033[0m\033[H\033[2J\033[3J" << std::flush;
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
    std::cout << "\033[0m\033[H\033[2J\033[3J" << std::flush;
    return kItems[sel].fps;
}

}  // namespace detail
}  // namespace ba