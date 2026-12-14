// wincheck.cpp — Windows 播放器的运行时自检（表驱动）
//
// 以前这 19 条断言散在 .github/workflows/build.yml 的内联脚本里：改一条要改 YAML、
// 本地没法跑、失败时只能在 CI 日志里翻。挪进仓库后，MSYS2 里一条命令就能跑完。
//
// 构建（MSYS2 / MINGW64）：g++ -std=c++17 -O2 -o build/wincheck.exe tools/wincheck.cpp
// 运行：build/wincheck.exe
//
// 说明：Windows 版播放器不解析命令行参数，全部通过 BADAPPLE_* 环境变量驱动，
// 所以这里的用例也是"设环境变量 + 重定向输出 + 检查退出码与文本"。

#include <cstdlib>
#include <ctime>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <sstream>
#include <string>
#include <vector>

#ifndef _WIN32
#include <sys/wait.h>
#endif

namespace fs = std::filesystem;

static int g_pass = 0, g_fail = 0, g_skip = 0;

static void ok(const std::string &m) { std::cout << "PASS  " << m << "\n", ++g_pass; }
static void bad(const std::string &m) { std::cout << "FAIL  " << m << "\n", ++g_fail; }
static void skp(const std::string &m) { std::cout << "SKIP  " << m << "\n", ++g_skip; }

static std::string quote(const std::string &s) { return "\"" + s + "\""; }

/* std::system 的返回值在 Windows 上就是退出码，在 POSIX 上是 wait status */
static int exit_of(int raw)
{
#ifdef _WIN32
    return raw;
#else
    if (WIFEXITED(raw)) return WEXITSTATUS(raw);
    return 128 + WTERMSIG(raw);
#endif
}

/* 设置环境变量 + 跑播放器，stdout/stderr 落到 out，返回真实退出码 */
static int run_player(const std::vector<std::string> &envs, const std::string &args, const fs::path &out)
{
    std::string cmd;
    for (const auto &e : envs) cmd += "set " + e + "&& ";
    cmd += quote("build\\badapple.exe");
    if (!args.empty()) cmd += " " + args;
    cmd += " > " + quote(out.string()) + " 2>&1";
    return exit_of(std::system(cmd.c_str()));
}

static std::string read_all(const fs::path &p)
{
    std::ifstream in(p, std::ios::binary);
    std::ostringstream ss;
    ss << in.rdbuf();
    return ss.str();
}

static long lines_of(const fs::path &p)
{
    std::ifstream in(p, std::ios::binary);
    long n = 0;
    std::string line;
    while (std::getline(in, line)) ++n;
    return n;
}

static bool contains(const fs::path &p, const std::string &needle)
{
    return read_all(p).find(needle) != std::string::npos;
}

static std::string head_bytes(const fs::path &p, size_t n)
{
    std::string s = read_all(p);
    return s.size() >= n ? s.substr(0, n) : s;
}

static std::string tail_bytes(const fs::path &p, size_t n)
{
    std::string s = read_all(p);
    return s.size() >= n ? s.substr(s.size() - n) : s;
}

/* 期望非零退出，且（可选）输出里出现某个 needle */
static void expect_reject(const std::string &name, const std::vector<std::string> &envs,
                          const std::string &args, const std::string &needle = "")
{
    fs::path out = fs::temp_directory_path() / ("wincheck-" + std::to_string(std::rand()) + ".txt");
    int rc = run_player(envs, args, out);
    bool hit = needle.empty() || contains(out, needle);
    fs::remove(out);
    if (rc != 0 && hit) ok(name);
    else bad(name + "（exit=" + std::to_string(rc) + (hit ? "" : "，文案不匹配") + "）");
}

int main()
{
    if (!fs::exists("build/badapple.exe")) {
        std::cout << "没有 build/badapple.exe，先编译\n";
        return 1;
    }
    if (!fs::exists("data/frames.bin")) {
        std::cout << "没有 data/frames.bin\n";
        return 1;
    }

    std::srand(static_cast<unsigned>(std::time(nullptr)));

    /* 截断用例的前置文件：取 frames.bin 前 5,000,000 字节 */
    {
        std::ifstream in("data/frames.bin", std::ios::binary);
        std::ofstream out("trunc.bin", std::ios::binary);
        std::vector<char> buf(1 << 16);
        long left = 5000000;
        while (left > 0 && in) {
            std::streamsize want = left < (long)buf.size() ? (std::streamsize)left : (std::streamsize)buf.size();
            in.read(buf.data(), want);
            std::streamsize got = in.gcount();
            if (got <= 0) break;
            out.write(buf.data(), got);
            left -= got;
        }
    }

    std::cout << "== 参数校验（环境变量入口） ==\n";
    expect_reject("负 start 被拒", {"BADAPPLE_PLAIN=1", "BADAPPLE_START=-1"}, "", "非负十进制整数");
    expect_reject("非数字 fps 被拒", {"BADAPPLE_PLAIN=1", "BADAPPLE_FPS=abc"}, "");
    expect_reject("负 limit 被拒", {"BADAPPLE_PLAIN=1", "BADAPPLE_LIMIT=-5"}, "");
    /* Windows 上 set X= 是删除变量而不是设空串，空环境变量这个状态不存在 */
    skp("空 start（Windows 无空环境变量，用例不适用）");
    expect_reject("start 越界被拒", {"BADAPPLE_PLAIN=1", "BADAPPLE_START=7000"}, "", "超出总帧数");
    expect_reject("截断帧文件被拦", {"BADAPPLE_PLAIN=1", "BADAPPLE_FILE=trunc.bin"}, "", "长度不符");
    expect_reject("非法 fps 45 被拒", {"BADAPPLE_PLAIN=1", "BADAPPLE_FPS=45"}, "", "fps 只能是");
    expect_reject("显式 PCM 缺失报错", {"BADAPPLE_PLAIN=1", "BADAPPLE_PCM=no-such.pcm"}, "", "打不开 PCM 文件");

    std::cout << "== 画面与光标 ==\n";
    {
        fs::path out = fs::temp_directory_path() / "wincheck-color.txt";
        run_player({"BADAPPLE_FPS=0", "BADAPPLE_START=4500", "BADAPPLE_LIMIT=1"}, "", out);
        std::string s = read_all(out);
        if (s.rfind("\033[?25l", 0) == 0) ok("彩色模式隐藏光标");
        else bad("彩色模式没有隐藏光标");
        if (s.size() >= 11 && s.compare(s.size() - 11, 11, "\033[?25h\033[0m\n") == 0) ok("退出恢复光标");
        else bad("退出没有恢复光标");
        fs::remove(out);
    }
    {
        fs::path out = fs::temp_directory_path() / "wincheck-plain.txt";
        run_player({"BADAPPLE_PLAIN=1", "BADAPPLE_FPS=0", "BADAPPLE_START=4500", "BADAPPLE_LIMIT=1"}, "", out);
        if (head_bytes(out, 1) != "\033") ok("--plain 不输出转义");
        else bad("--plain 混入转义");
        fs::remove(out);
    }

    std::cout << "== 边界 ==\n";
    {
        fs::path out = fs::temp_directory_path() / "wincheck-b1.txt";
        int rc = run_player({"BADAPPLE_PLAIN=1", "BADAPPLE_FPS=0", "BADAPPLE_START=6571", "BADAPPLE_LIMIT=10"}, "", out);
        long n = lines_of(out);
        if (rc == 0 && n == 30) ok("start=6571 只剩 1 帧（30 行）");
        else bad("start=6571（exit=" + std::to_string(rc) + "，行数=" + std::to_string(n) + "）");
        fs::remove(out);
    }
    {
        fs::path out = fs::temp_directory_path() / "wincheck-b2.txt";
        int rc = run_player({"BADAPPLE_PLAIN=1", "BADAPPLE_FPS=0", "BADAPPLE_START=6570", "BADAPPLE_LIMIT=5000"}, "", out);
        long n = lines_of(out);
        if (rc == 0 && n == 60) ok("limit 越过末尾收在文件尾（60 行）");
        else bad("limit 越界（exit=" + std::to_string(rc) + "，行数=" + std::to_string(n) + "）");
        fs::remove(out);
    }
    {
        fs::path out = fs::temp_directory_path() / "wincheck-b3.txt";
        int rc = run_player({"BADAPPLE_PLAIN=1", "BADAPPLE_FPS=0", "BADAPPLE_LIMIT=0"}, "", out);
        long n = lines_of(out);
        if (rc == 0 && n == 0) ok("limit 0 不播（exit 0）");
        else bad("limit 0（exit=" + std::to_string(rc) + "，行数=" + std::to_string(n) + "）");
        fs::remove(out);
    }

    std::cout << "== 全片 ==\n";
    {
        fs::path out = fs::temp_directory_path() / "wincheck-full.txt";
        int rc = run_player({"BADAPPLE_PLAIN=1", "BADAPPLE_FPS=0"}, "", out);
        long n = lines_of(out);
        if (rc == 0 && n == 6572L * 30) ok("全片播完 197160 行、exit 0");
        else bad("全片（exit=" + std::to_string(rc) + "，行数=" + std::to_string(n) + "）");
        fs::remove(out);
    }

    std::cout << "== 60 帧档画面比对 ==\n";
    {
        fs::path out = fs::path("wincheck-s60.txt");
        run_player({"BADAPPLE_PLAIN=1", "BADAPPLE_FPS=60", "BADAPPLE_START=500", "BADAPPLE_LIMIT=61"}, "", out);
        fs::path log = fs::path("wincheck-fc.log");
        std::string cmd = quote((fs::absolute("build/tools/win64/frames_check.exe")).string()) + " " +
                          quote(fs::absolute(out).string()) + " " +
                          quote(fs::absolute("data/frames60.bin").string()) + " 500 61 > " +
                          quote(fs::absolute(log).string()) + " 2>&1";
        int rc = exit_of(std::system(cmd.c_str()));
        if (rc == 0) {
            ok("60fps 画面与帧数据一致");
        } else {
            bad("60fps 画面比对（exit=" + std::to_string(rc) + "）");
            std::cout << "      frames_check 输出：" << read_all(log).substr(0, 400) << "\n";
        }
        fs::remove(log);
        fs::remove(out);
    }

    std::cout << "-----------------------------------\n";
    std::cout << "PASS " << g_pass << "  FAIL " << g_fail << "  SKIP " << g_skip << "\n";
    return g_fail == 0 ? 0 : 1;
}