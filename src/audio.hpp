// audio.hpp — 后台音频播放（探测可用后端，失败则静默降级）
#pragma once
#include <cstdio>
#include <cstdlib>
#include <sys/stat.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <cmath>
#include <chrono>
#include <thread>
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