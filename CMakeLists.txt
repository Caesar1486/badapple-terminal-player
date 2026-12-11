# CMakeLists.txt — Bad Apple!! 终端字符动画播放器
cmake_minimum_required(VERSION 3.16)
project(badapple-terminal-player LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

add_executable(badapple src/main.cpp)

target_include_directories(badapple PRIVATE src)

target_compile_options(badapple PRIVATE
    -Wall -Wextra -Wpedantic
)

# 节拍器与后台音频进程依赖 POSIX 线程
find_package(Threads REQUIRED)
target_link_libraries(badapple PRIVATE Threads::Threads)
