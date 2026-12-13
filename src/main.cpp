// Bad Apple!! 终端字符动画播放器（C++17，零第三方依赖）
#include <iostream>
#include <filesystem>
#include <chrono>
#include <thread>
#include <string>
#include "args.hpp"
#include "config.hpp"
#include "movie.hpp"
#include "menu.hpp"
#include "renderer.hpp"

namespace {

void print_help() {
    std::cout <<
        "Bad Apple!! 终端字符动画播放器\n"
        "用法: badapple [选项]\n"
        "  --data 路径      帧数据文件 (默认 data/frames.bin)\n"
        "  --fps 数值       播放帧率 (默认弹菜单选择 30/60)\n"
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

        // 启动信息（真实数据，来自加载结果与文件本身）
        {
            std::string path = args.data;
            std::uintmax_t size = 0;
            try { size = std::filesystem::file_size(path); } catch (...) {}
            std::cout << "Bad Apple!!  终端播放器  C++17\n";
            std::cout << "  作者  忧渊   github.com/Caesar1486/badapple-terminal-player\n";
            std::cout << "  数据  " << path;
            if (size) std::cout << "   " << size << " B";
            std::cout << "\n";
            std::cout << "  帧数  " << movie.frames
                      << "   网格  " << movie.width << "x" << movie.height << "\n";
            std::cout << "  渲染  " << (args.opt.truecolor ? "真彩色" : "256 色")
                      << "   目标  " << args.opt.fps << " fps\n";
            std::cout << std::flush;
            std::this_thread::sleep_for(std::chrono::milliseconds(1700));
        }

        ba::install_signal_handlers();

        // 没有在命令行指定帧率时，先让用户选一档，选了就直接用对应的音轨
        if (!args.fps_set) {
            const double picked = ba::detail::choose_fps(args.opt.fps, movie.frames);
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
