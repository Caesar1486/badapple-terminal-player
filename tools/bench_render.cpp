// 渲染性能基准：统计单帧拼接耗时（不含节拍等待与终端输出）。
// 编译: g++ -std=c++17 -O2 -Wall -Wextra -Wpedantic tools/bench_render.cpp -o /tmp/bench
// 运行: /tmp/bench [frames.bin]
#include "../src/movie.hpp"
#include "../src/renderer.hpp"
#include <chrono>
#include <cstdio>
#include <string>

using clk = std::chrono::steady_clock;

// 返回平均单帧耗时（微秒）
static double bench(const ba::Movie& m, int cols, int rows, bool truecolor, int rounds) {
    std::string out;
    for (uint32_t i = 0; i < 10 && i < m.frames; ++i)  // 预热
        ba::compose_frame(m, i, out, truecolor, cols, rows);

    auto t0 = clk::now();
    for (int r = 0; r < rounds; ++r)
        for (uint32_t i = 0; i < m.frames; ++i)
            ba::compose_frame(m, i, out, truecolor, cols, rows);
    auto t1 = clk::now();

    const double sec = std::chrono::duration<double>(t1 - t0).count();
    const double frames = static_cast<double>(rounds) * m.frames;
    return sec / frames * 1e6;
}

int main(int argc, char** argv) {
    const std::string path = argc > 1 ? argv[1] : "data/frames.bin";
    const ba::Movie m = ba::load_movie(path);
    std::printf("帧数 %u  尺寸 %dx%d\n", m.frames, m.width, m.height);

    const int rounds = 3;
    const double a = bench(m, m.width, m.height, true, rounds);
    std::printf("1:1   真彩色: %.1f μs/帧  等效 %.0f fps\n", a, 1e6 / a);
    const double b = bench(m, 60, 20, true, rounds);
    std::printf("60x20 真彩色: %.1f μs/帧  等效 %.0f fps\n", b, 1e6 / b);
    const double c = bench(m, m.width, m.height, false, rounds);
    std::printf("1:1   256色 : %.1f μs/帧  等效 %.0f fps\n", c, 1e6 / c);
    return 0;
}
