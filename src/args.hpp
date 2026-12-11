// args.hpp — 命令行参数解析
#pragma once
#include <stdexcept>
#include <string>
#include "player.hpp"

namespace ba {

struct Args {
    std::string data = "data/frames.bin";
    std::string mode = "play";   // play | info | dump | help
    uint32_t number = 0;
    PlayOptions opt;
};

inline Args parse_args(int argc, char** argv) {
    Args a;
    for (int i = 1; i < argc; ++i) {
        std::string k = argv[i];
        auto need = [&](const char* name) -> std::string {
            if (i + 1 >= argc) throw std::runtime_error(std::string("缺少参数: ") + name);
            return argv[++i];
        };
        if (k == "--data")   a.data = need("data");
        else if (k == "--limit")  a.opt.limit = std::stoul(need("limit"));
        else if (k == "--loop")  a.opt.loop = true;
        else if (k == "--fps")   a.opt.fps = std::stod(need("fps"));
        else if (k == "--no-audio") a.opt.audio = false;
        else if (k == "--audio")  a.opt.audio_path = need("audio");
        else if (k == "--color") {
            std::string mode = need("color");
            if (mode == "true" || mode == "truecolor" || mode == "24bit")
                a.opt.truecolor = true;
            else if (mode == "256" || mode == "ansi256")
                a.opt.truecolor = false;
            else throw std::runtime_error("color 可选: true / 256");
        }
        else if (k == "--dump")  { a.mode = "dump"; a.number = std::stoul(need("dump")); }
        else if (k == "--info")  a.mode = "info";
        else if (k == "--help" || k == "-h") a.mode = "help";
        else throw std::runtime_error("未知参数: " + k);
    }
    if (a.opt.fps <= 0 || a.opt.fps > 240)
        throw std::runtime_error("fps 需在 0..240 之间");
    return a;
}

}  // namespace ba
