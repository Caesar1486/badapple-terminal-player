// config.hpp — 集中默认值、常量与退出码
#pragma once
#include <cstdint>
#include <string>

namespace ba {

// 默认路径（相对项目根目录）
inline constexpr const char* kDefaultDataPath  = "data/frames.bin";
inline constexpr const char* kDefaultAudioPath = "assets/audio_30.mp3";

// 播放结束后的致谢画面（--outro 可覆盖，--no-outro 关闭）
inline constexpr const char* kDefaultOutro =
    "Bad Apple!!\n"
    "感谢大家的观看\n"
    "\n"
    "导演  忧渊\n"
    "编剧  忧渊\n"
    "主演  忧渊\n"
    "剪辑  忧渊\n"
    "配乐  忧渊\n"
    "后期  忧渊\n"
    "\n"
    "GitHub  github.com/Caesar1486/badapple-terminal-player\n"
    "\n"
    "看到这了，一键三连走一个";

// 致谢画面停留秒数
inline constexpr int kOutroSeconds = 5;

// 播放参数边界
inline constexpr double kDefaultFps = 30.0;
inline constexpr int    kMaxFps     = 60;

// 进程退出码
inline constexpr int EXIT_OK   = 0;
inline constexpr int EXIT_FAIL = 1;

}  // namespace ba
