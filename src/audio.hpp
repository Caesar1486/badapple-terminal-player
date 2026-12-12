// audio.hpp — 后台音频播放（探测可用后端，失败则静默降级）
#pragma once
#include <cstdlib>
#include <fstream>
#include <iostream>
#include <string>
#include <vector>
#include <signal.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>

namespace ba {

class AudioPlayer {
public:
    AudioPlayer() = default;
    ~AudioPlayer() { stop(); }

    AudioPlayer(const AudioPlayer&) = delete;
    AudioPlayer& operator=(const AudioPlayer&) = delete;

    // 探测可用后端并后台播放 wav；loop=true 时音轨循环
    // 返回 false 表示无可用后端/文件缺失（画面照常）
    bool start(const std::string& wav, bool loop = false) {
        {
            std::ifstream probe(wav, std::ios::binary);
            if (!probe) {
                std::cerr << "⚠️ 音频文件缺失，将静音播放: " << wav << "\n";
                return false;
            }
        }
        const std::vector<std::string> argv = pick_backend(wav, loop);
        if (argv.empty()) {
            std::cerr << "⚠️ 未找到可用音频后端，将静音播放"
                         "（Android/Termux 下执行 pkg install mpv 即可出声）\n";
            return false;
        }

        pid_ = fork();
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

    void stop() {
        if (pid_ > 0) {
            kill(pid_, SIGTERM);
            waitpid(pid_, nullptr, 0);
            pid_ = -1;
        }
    }

private:
    pid_t pid_ = -1;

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

    // aplay 只在系统真的暴露声卡时才有意义（Termux 里通常没有）
    static bool aplay_usable() {
        if (!command_exists("aplay")) return false;
        return std::system("aplay -l 2>/dev/null | grep -q '^card'") == 0;
    }

    static std::vector<std::string> mpv_args(const std::string& wav, bool opensles, bool loop) {
        std::vector<std::string> a{"mpv", "--no-config", "--really-quiet", "--no-video"};
        if (opensles) a.emplace_back("--ao=opensles");
        if (loop) a.emplace_back("--loop-file=inf");
        a.push_back(wav);
        return a;
    }

    static std::vector<std::string> pick_backend(const std::string& wav, bool loop) {
        const bool has_mpv = command_exists("mpv");
        const bool has_ffplay = command_exists("ffplay");
        const bool has_aplay = aplay_usable();

        if (on_termux()) {
            // mpv 的 OpenSL ES 输出是 Termux 里唯一稳定的出声路径
            if (has_mpv) return mpv_args(wav, true, loop);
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
            if (has_mpv) return mpv_args(wav, false, loop);
        }
        return {};
    }
};

}  // namespace ba