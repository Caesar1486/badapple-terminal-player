// test_core.cpp — 核心逻辑自测（零第三方依赖，断言直接在本机运行）
// 编译: g++ -std=c++17 -O2 -Wall -Wextra -Wpedantic tests/test_core.cpp -o tests/test_core
#include <cstdint>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>

#include "../src/config.hpp"
#include "../src/movie.hpp"
#include "../src/renderer.hpp"
#include "../src/args.hpp"

namespace fs = std::filesystem;

static int g_pass = 0;
static int g_fail = 0;

#define CHECK(cond)                                                        \
    do {                                                                    \
        if (cond) { ++g_pass; }                                            \
        else { ++g_fail; std::cerr << "  FAIL " << #cond << " line "       \
                                    << __LINE__ << "\n"; }                  \
    } while (0)

// 写出一个 BADP v2 帧文件；像素流由调用方给出
static fs::path write_bin(const std::string& magic, uint16_t version,
                          uint16_t w, uint16_t h, uint32_t frames,
                          const std::vector<uint8_t>& pixels) {
    fs::path p = fs::temp_directory_path() / "ba_test.bin";
    std::ofstream f(p, std::ios::binary);
    f.write(magic.c_str(), 4);
    uint8_t hdr[10];
    auto put16 = [&](int off, uint16_t v) {
        hdr[off] = static_cast<uint8_t>(v & 0xff);
        hdr[off + 1] = static_cast<uint8_t>(v >> 8);
    };
    auto put32 = [&](int off, uint32_t v) {
        hdr[off] = static_cast<uint8_t>(v & 0xff);
        hdr[off + 1] = static_cast<uint8_t>((v >> 8) & 0xff);
        hdr[off + 2] = static_cast<uint8_t>((v >> 16) & 0xff);
        hdr[off + 3] = static_cast<uint8_t>((v >> 24) & 0xff);
    };
    put16(0, version); put16(2, w); put16(4, h); put32(6, frames);
    f.write(reinterpret_cast<const char*>(hdr), sizeof(hdr));
    if (!pixels.empty())
        f.write(reinterpret_cast<const char*>(pixels.data()), pixels.size());
    f.close();
    return p;
}

static void test_shade_threshold() {
    CHECK(ba::shade_char(0) == '#');
    CHECK(ba::shade_char(63) == '#');
    CHECK(ba::shade_char(64) == '*');
    CHECK(ba::shade_char(127) == '*');
    CHECK(ba::shade_char(128) == '.');
    CHECK(ba::shade_char(191) == '.');
    CHECK(ba::shade_char(192) == ' ');
    CHECK(ba::shade_char(255) == ' ');
}

static void test_lut() {
    const auto& lut = ba::pseudo_lut();
    CHECK(lut.size() == 256);
    // 首尾锚点色
    CHECK(lut[0][0] == 59 && lut[0][1] == 10 && lut[0][2] == 10);
    CHECK(lut[255][0] == 251 && lut[255][1] == 243 && lut[255][2] == 226);
}

static void test_le_convert() {
    uint8_t b16[] = {0x34, 0x12};
    CHECK(ba::detail::le16(b16) == 0x1234);
    uint8_t b32[] = {0x78, 0x56, 0x34, 0x12};
    CHECK(ba::detail::le32(b32) == 0x12345678u);
}

static void test_load_valid() {
    std::vector<uint8_t> px = {10, 20, 30, 40};  // 2x2 一帧
    fs::path p = write_bin("BADP", 2, 2, 2, 1, px);
    ba::Movie m = ba::load_movie(p.string());
    CHECK(m.width == 2);
    CHECK(m.height == 2);
    CHECK(m.frames == 1);
    CHECK(m.packed.size() == 1);
    CHECK(m.packed[0] == px);
    fs::remove(p);
}

static void test_load_corrupt() {
    // 魔数不符
    fs::path p1 = write_bin("XXXX", 2, 2, 2, 1, {1, 2, 3, 4});
    bool threw = false;
    try { ba::load_movie(p1.string()); } catch (const std::runtime_error&) { threw = true; }
    CHECK(threw);
    fs::remove(p1);

    // 版本不符
    fs::path p2 = write_bin("BADP", 1, 2, 2, 1, {1, 2, 3, 4});
    threw = false;
    try { ba::load_movie(p2.string()); } catch (const std::runtime_error&) { threw = true; }
    CHECK(threw);
    fs::remove(p2);

    // 帧头后字节截断
    fs::path p3 = write_bin("BADP", 2, 2, 2, 1, {});
    threw = false;
    try { ba::load_movie(p3.string()); } catch (const std::runtime_error&) { threw = true; }
    CHECK(threw);
    fs::remove(p3);
}

static void test_args() {
    // 数值解析兜底
    CHECK(ba::detail::parse_u32("42", "x") == 42u);
    bool threw = false;
    try { ba::detail::parse_u32("abc", "x"); } catch (const std::runtime_error&) { threw = true; }
    CHECK(threw);

    auto run = [](std::vector<const char*> argv) {
        return ba::parse_args(static_cast<int>(argv.size()),
                              const_cast<char**>(argv.data()));
    };

    // 默认值来自集中配置
    ba::Args a = run({"prog"});
    CHECK(a.opt.fps == ba::kDefaultFps);
    CHECK(a.data == ba::kDefaultDataPath);

    // fps 越界 / 为 0 / 未知参数均报错
    threw = false;
    try { run({"prog", "--fps", "300"}); } catch (const std::runtime_error&) { threw = true; }
    CHECK(threw);
    threw = false;
    try { run({"prog", "--fps", "0"}); } catch (const std::runtime_error&) { threw = true; }
    CHECK(threw);
    threw = false;
    try { run({"prog", "--bogus"}); } catch (const std::runtime_error&) { threw = true; }
    CHECK(threw);
}

static void test_render_1to1() {
    // 2x2 帧，四档各取一格：# / * / . / 空格
    std::vector<uint8_t> px = {0, 100, 150, 255};
    fs::path p = write_bin("BADP", 2, 2, 2, 1, px);
    ba::Movie m = ba::load_movie(p.string());
    std::string out;
    ba::compose_frame(m, 0, out, true, 6, 4);  // 网格不小于源帧：1:1 居中

    std::vector<std::string> lines;
    std::string cur;
    for (size_t i = 0; i < out.size();) {
        if (out[i] == '\033') { while (i < out.size() && out[i] != 'm') ++i; if (i < out.size()) ++i; continue; }
        if (out[i] == '\n') { lines.push_back(cur); cur.clear(); } else cur.push_back(out[i]);
        ++i;
    }
    if (!cur.empty()) lines.push_back(cur);

    CHECK(lines.size() == 4);
    CHECK(lines[1].size() == 6);
    CHECK(lines[1][2] == '#');
    CHECK(lines[1][3] == '*');
    CHECK(lines[2][2] == '.');
    CHECK(lines[2][3] == ' ');
    CHECK(lines[1][0] == ' ' && lines[1][1] == ' ' && lines[1][4] == ' ' && lines[1][5] == ' ');
    fs::remove(p);
}

int main() {
    test_shade_threshold();
    test_lut();
    test_le_convert();
    test_load_valid();
    test_load_corrupt();
    test_args();
    test_render_1to1();

    std::cout << "自测通过 " << g_pass << " 项，失败 " << g_fail << " 项\n";
    return g_fail == 0 ? EXIT_SUCCESS : EXIT_FAILURE;
}
