// args.hpp — 命令行参数解析与校验
#pragma once
#include <cstdint>
#include <stdexcept>
#include <string>
#include "config.hpp"
#include "player.hpp"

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
