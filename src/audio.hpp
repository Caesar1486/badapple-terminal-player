// audio.hpp — 后台音频播放（调用系统音频后端，失败则静默降级）
#pragma once
#include <cstdlib>
#include <fstream>
#include <iostream>
#include <string>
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

    // 探测可用后端并后台播放 wav；返回 false 表示无可用后端/文件缺失（画面照常）
    bool start(const std::string& wav) {
        {
            std::ifstream probe(wav, std::ios::binary);
            if (!probe) {
                std::cerr << "⚠️ 音频文件缺失，将静音播放: " << wav << "\n";
                return false;
            }
        }
        std::string backend;
        if (command_exists("aplay"))       backend = "aplay -q \"" + wav + "\"";
        else if (command_exists("ffplay")) backend = "ffplay -nodisp -autoexit -loglevel quiet \"" + wav + "\"";
        if (backend.empty()) return false;

        pid_ = fork();
        if (pid_ < 0) return false;
        if (pid_ == 0) {
            // 子进程：执行音频命令（必须传 c_str()）
            execl("/bin/sh", "sh", "-c", backend.c_str(), (char*)nullptr);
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
        return std::system(p.c_str()) == 0;
    }
};

}  // namespace ba
