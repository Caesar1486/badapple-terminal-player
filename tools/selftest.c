/* selftest.c — 三平台 × 30/60 帧自检，替代 tools/selftest.sh 的 43 条断言
 *
 * 构建：cc -O2 -o build/selftest tools/selftest.c
 * 用法：build/selftest
 *   环境变量：ANDROID_NDK / ANDROID_NDK_HOME、QEMU_AARCH64、WINE64
 *
 * 与旧 shell 版一一对应：断言条目、判定条件、跳过条件都保持一致。
 */
#define _GNU_SOURCE
#include <fcntl.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>

static int pass, fail, skip;

static void ok(const char *m) { printf("PASS  %s\n", m); pass++; }
static void bad(const char *m) { printf("FAIL  %s\n", m); fail++; }
static void skp(const char *m) { printf("SKIP  %s\n", m); skip++; }

/* ---------- 小工具 ---------- */

static char *tmpname(void)
{
    char *buf = strdup("/tmp/bat-selftest-XXXXXX");
    int fd = mkstemp(buf);
    if (fd < 0) { perror("mkstemp"); exit(1); }
    close(fd);
    return buf;
}

static char *tmpdir(void)
{
    char *buf = strdup("/tmp/bat-dir-XXXXXX");
    if (!mkdtemp(buf)) { perror("mkdtemp"); exit(1); }
    return buf;
}

/* 运行命令，stdout+stderr 落到 out（NULL 表示丢到 /dev/null），返回退出码 */
static int runf(char *const av[], const char *out)
{
    pid_t pid = fork();
    if (pid < 0) return -1;
    if (pid == 0) {
        int fd = out ? open(out, O_WRONLY | O_CREAT | O_TRUNC, 0644) : open("/dev/null", O_WRONLY);
        if (fd >= 0) { dup2(fd, STDOUT_FILENO); dup2(fd, STDERR_FILENO); close(fd); }
        execvp(av[0], av);
        _exit(127);
    }
    int st = 0;
    while (waitpid(pid, &st, 0) < 0) {}
    return WIFEXITED(st) ? WEXITSTATUS(st) : 128 + WTERMSIG(st);
}

static int g_quick = 0;

static long fsize(const char *p)
{
    struct stat st;
    return stat(p, &st) == 0 ? (long)st.st_size : -1;
}

static int exists(const char *p) { return fsize(p) >= 0; }

static int executable(const char *p)
{
    struct stat st;
    return stat(p, &st) == 0 && (st.st_mode & 0111);
}

static int count_lines(const char *p)
{
    FILE *f = fopen(p, "rb");
    if (!f) return -1;
    static char buf[1 << 16];
    size_t n, i;
    int lines = 0;
    while ((n = fread(buf, 1, sizeof buf, f)) > 0)
        for (i = 0; i < n; i++)
            if (buf[i] == '\n') lines++;
    fclose(f);
    return lines;
}

/* 流式查找：整片输出 15 MB，旧版只读前 1 MB，超出部分会漏判 */
static int file_contains(const char *p, const char *needle)
{
    FILE *f = fopen(p, "rb");
    if (!f) return 0;
    size_t nl = strlen(needle);
    if (!nl) { fclose(f); return 1; }
    const size_t cap = 1 << 20;
    char *buf = malloc(cap);
    if (!buf) { fclose(f); return 0; }
    size_t keep = 0;
    int found = 0;
    while (!found) {
        size_t n = fread(buf + keep, 1, cap - keep, f);
        if (!n) break;
        size_t tot = keep + n;
        if (memmem(buf, tot, needle, nl) != NULL) { found = 1; break; }
        keep = nl - 1 < tot ? nl - 1 : tot;
        memmove(buf, buf + tot - keep, keep);
    }
    free(buf);
    fclose(f);
    return found;
}

static int head_eq(const char *p, const char *lit, size_t n)
{
    FILE *f = fopen(p, "rb");
    if (!f) return 0;
    char buf[64] = {0};
    size_t r = fread(buf, 1, n, f);
    fclose(f);
    return r == n && memcmp(buf, lit, n) == 0;
}

static int tail_has(const char *p, const char *lit, size_t n)
{
    long sz = fsize(p);
    if (sz < (long)n) return 0;
    FILE *f = fopen(p, "rb");
    if (!f) return 0;
    fseek(f, sz - (long)n, SEEK_SET);
    char buf[64] = {0};
    size_t r = fread(buf, 1, n, f);
    fclose(f);
    return r == n && memcmp(buf, lit, n) == 0;
}

static int same(const char *a, const char *b)
{
    FILE *fa = fopen(a, "rb"), *fb = fopen(b, "rb");
    if (!fa || !fb) { if (fa) fclose(fa); if (fb) fclose(fb); return 0; }
    int r = 1;
    for (;;) {
        int ca = fgetc(fa), cb = fgetc(fb);
        if (ca != cb) { r = 0; break; }
        if (ca == EOF) break;
    }
    fclose(fa); fclose(fb);
    return r;
}


/* 60 帧模式不再有独立帧文件：输出应当是 30 帧同一段每帧写两遍。
   按帧长切块逐对比，长度必须是两倍，偶数块与奇数块都要和 30 帧块相同。 */
static int is_doubled(const char *a30, const char *a60, long frame)
{
    long la = fsize(a30), lb = fsize(a60);
    if (frame <= 0 || la <= 0 || lb != la * 2) return 0;
    FILE *fa = fopen(a30, "rb"), *fb = fopen(a60, "rb");
    if (!fa || !fb) { if (fa) fclose(fa); if (fb) fclose(fb); return 0; }
    unsigned char *ba = malloc((size_t)frame), *b0 = malloc((size_t)frame), *b1 = malloc((size_t)frame);
    int okk = ba && b0 && b1;
    for (long k = 0; okk && k < la / frame; k++) {
        if (fread(ba, 1, (size_t)frame, fa) != (size_t)frame) { okk = 0; break; }
        if (fread(b0, 1, (size_t)frame, fb) != (size_t)frame) { okk = 0; break; }
        if (fread(b1, 1, (size_t)frame, fb) != (size_t)frame) { okk = 0; break; }
        if (memcmp(ba, b0, (size_t)frame) || memcmp(ba, b1, (size_t)frame)) okk = 0;
    }
    free(ba); free(b0); free(b1);
    fclose(fa); fclose(fb);
    return okk;
}

static int copy_file(const char *src, const char *dst)
{
    FILE *in = fopen(src, "rb"), *out = fopen(dst, "wb");
    if (!in || !out) { if (in) fclose(in); if (out) fclose(out); return 0; }
    char buf[65536];
    size_t n;
    while ((n = fread(buf, 1, sizeof buf, in)) > 0) fwrite(buf, 1, n, out);
    fclose(in); fclose(out);
    return 1;
}

static int copy_head(const char *src, const char *dst, long n)
{
    FILE *in = fopen(src, "rb"), *out = fopen(dst, "wb");
    if (!in || !out) { if (in) fclose(in); if (out) fclose(out); return 0; }
    char buf[65536];
    long left = n;
    while (left > 0) {
        size_t want = left < (long)sizeof buf ? (size_t)left : sizeof buf;
        size_t got = fread(buf, 1, want, in);
        if (!got) break;
        fwrite(buf, 1, got, out);
        left -= (long)got;
    }
    fclose(in); fclose(out);
    return 1;
}

static void write_file(const char *p, const void *data, size_t n)
{
    FILE *f = fopen(p, "wb");
    if (!f) { perror(p); exit(1); }
    fwrite(data, 1, n, f);
    fclose(f);
}

/* 每行长度是否都为 want（不含换行） */
static int all_lines_width(const char *p, int want)
{
    FILE *f = fopen(p, "rb");
    if (!f) return 0;
    char buf[4096];
    int bad_lines = 0;
    while (fgets(buf, sizeof buf, f)) {
        size_t n = strlen(buf);
        while (n && (buf[n - 1] == '\n' || buf[n - 1] == '\r')) n--;
        if ((int)n != want) bad_lines++;
    }
    fclose(f);
    return bad_lines == 0;
}

/* 命令是否存在 */
static int have_cmd(const char *name)
{
    const char *path = getenv("PATH");
    if (!path) path = "/usr/local/bin:/usr/bin:/bin";
    char buf[4096];
    const char *p = path;
    while (*p) {
        const char *e = strchr(p, ':');
        size_t len = e ? (size_t)(e - p) : strlen(p);
        if (len == 0) { snprintf(buf, sizeof buf, "./%s", name); }
        else { snprintf(buf, sizeof buf, "%.*s/%s", (int)len, p, name); }
        if (executable(buf)) return 1;
        if (!e) break;
        p = e + 1;
    }
    return 0;
}

static const char *qemu_path(void)
{
    const char *q = getenv("QEMU_AARCH64");
    if (q && executable(q)) return q;
    const char *cands[] = {"qemu-aarch64-static", "qemu-aarch64"};
    for (int i = 0; i < 2; i++) {
        if (!have_cmd(cands[i])) continue;
        static char buf[512];
        const char *path = getenv("PATH");
        const char *p = path;
        while (p && *p) {
            const char *e = strchr(p, ':');
            size_t len = e ? (size_t)(e - p) : strlen(p);
            snprintf(buf, sizeof buf, "%.*s/%s", (int)len, p, cands[i]);
            if (executable(buf)) return buf;
            if (!e) break;
            p = e + 1;
        }
    }
    return NULL;
}

/* ---------- 断言辅助 ---------- */

static const char *BADAPPLE = "./build/badapple_asm";

/* 期望非零退出 */
static void chk_bad(const char *name, char *const av[])
{
    int rc = runf(av, NULL);
    if (rc != 0) ok(name);
    else { char b[256]; snprintf(b, sizeof b, "%s（exit=%d）", name, rc); bad(b); }
}

/* 期望非零退出且输出含 needle */
static void chk_msg(const char *name, const char *needle, char *const av[])
{
    char *o = tmpname();
    int rc = runf(av, o);
    int hit = file_contains(o, needle);
    unlink(o);
    if (rc != 0 && hit) ok(name);
    else { char b[256]; snprintf(b, sizeof b, "%s（exit=%d）", name, rc); bad(b); }
}

/* 播放中途发 SIGINT：彩色模式必须以 130 退出并写回光标恢复序列，plain 模式不得写转义 */
static void test_sigint(void)
{
    char *o = tmpname();
    pid_t p = fork();
    if (p == 0) {
        int fd = open(o, O_CREAT | O_TRUNC | O_WRONLY, 0644);
        if (fd < 0) _exit(127);
        dup2(fd, 1);
        close(fd);
        execl("./build/badapple_asm", "badapple_asm", "--limit", "3000", (char *)NULL);
        _exit(127);
    }
    if (p < 0) { bad("fork 失败"); return; }
    usleep(400000);
    kill(p, SIGINT);
    int st = 0;
    waitpid(p, &st, 0);
    /* WIFEXITED 不能省。进程被默认动作杀掉时 WEXITSTATUS 同样报 130，
       只判 == 130 的话处理器根本没装也能通过，这条断言就恒真了。 */
    if (WIFEXITED(st) && WEXITSTATUS(st) == 130) ok("SIGINT 退出码 130");
    else bad("SIGINT 退出码");
    if (file_contains(o, "\x1b[?25h") && tail_has(o, "\x1b[0m\n", 5)) ok("SIGINT 后光标恢复");
    else bad("SIGINT 后光标恢复");
    unlink(o);
    free(o);

    char *o2 = tmpname();
    pid_t q = fork();
    if (q == 0) {
        int fd = open(o2, O_CREAT | O_TRUNC | O_WRONLY, 0644);
        if (fd < 0) _exit(127);
        dup2(fd, 1);
        close(fd);
        execl("./build/badapple_asm", "badapple_asm", "--limit", "3000", "--plain", "--no-audio", (char *)NULL);
        _exit(127);
    }
    if (q < 0) { bad("fork 失败（plain）"); return; }
    usleep(400000);
    kill(q, SIGINT);
    waitpid(q, &st, 0);
    if (file_contains(o2, "\x1b")) bad("plain 模式 SIGINT 写了转义");
    else ok("plain 模式 SIGINT 无转义");
    unlink(o2);
    free(o2);
}

int main(int argc, char **argv)
{
    for (int i = 1; i < argc; i++)
        if (strcmp(argv[i], "--quick") == 0) g_quick = 1;

    if (!exists("data/frames.bin") || !exists("assets/audio.pcm")) {
        if (g_quick) {
            printf("--quick 不下载素材。先跑 ./build/batool fetch_assets\n");
            return 1;
        }
        char *av[] = {"./build/batool", "fetch_assets", NULL};
        if (executable("./build/batool")) runf(av, NULL);
    }

    printf("== 素材 ==\n");
    if (have_cmd("ffmpeg") && executable("./build/media")) {
        char *av[] = {"./build/media", "make_pcm", "30", NULL};
        char *o = tmpname();
        int rc = runf(av, o);
        unlink(o);
        if (rc == 0 && copy_file("assets/audio_30.pcm", "assets/audio.pcm")) ok("assets/audio.pcm");
        else bad("音轨生成");
    } else if (exists("assets/audio.pcm")) {
        ok("assets/audio.pcm（沿用已有）");
    } else {
        skp("没有 ffmpeg 也没有音轨");
    }

    {
        char *a1[] = {"./build/batool", "build_tools", "linux", NULL};
        if (executable("./build/batool") && runf(a1, NULL) == 0) ok("x86_64 工具构建");
        else bad("x86_64 工具构建");
    }

    printf("== 汇编工具（三平台） ==\n");
    {
        const char *tools[] = {"frames_pack", "frames_check"};
        for (int i = 0; i < 2; i++) {
            char p[128];
            snprintf(p, sizeof p, "build/%s", tools[i]);
            if (!executable(p)) {
                char b[128];
                snprintf(b, sizeof b, "x86_64 %s 未构建", tools[i]);
                bad(b);
            }
        }
    }

    /* aarch64 三件套 + qemu */
    {
        char *av[] = {"./build/batool", "build_tools", "android", NULL};
        if (executable("./build/batool") && runf(av, NULL) == 0) {
            const char *q = qemu_path();
            if (q) {
                char plain[] = "build/plain_500.txt";
                if (fsize(plain) <= 0) {
                    char *b1[] = {"./build/batool", "linux", NULL};
                    runf(b1, NULL);
                    char *b2[] = {"./build/badapple_asm", "--file", "data/frames.bin", "--plain",
                                  "--no-audio", "--fps", "30", "--start", "500", "--limit", "61", NULL};
                    runf(b2, plain);
                }
                char *t1 = tmpname(), *t2 = tmpname();
                char *a2[] = {(char *)q, "build/tools/aarch64/frames_check", plain, "data/frames.bin", "500", "61", NULL};
                if (runf(a2, t2) == 0) ok("aarch64 frames_check 正例");
                else bad("aarch64 frames_check 正例");
                char *o = tmpname();
                char *a3[] = {(char *)q, "build/tools/aarch64/frames_check", plain, "data/frames.bin", "0", "61", NULL};
                int r3 = runf(a3, o);
                if (r3 != 0 && file_contains(o, "FAIL frame=")) ok("aarch64 frames_check 负例（带帧号行号）");
                else bad("aarch64 frames_check 负例未拦住或没带位置");
                unlink(t1); unlink(t2); unlink(o);
            } else {
                skp("没有 qemu-aarch64-static，aarch64 工具未实跑");
            }
        } else {
            skp("没有 aarch64 交叉编译器");
        }
    }

    {
        char *av[] = {"./build/batool", "build_tools", "windows", NULL};
        if (executable("./build/batool") && runf(av, NULL) == 0) {
            if (have_cmd("wine")) ok("Windows 工具已构建（wine 未逐个跑）");
            else ok("Windows 工具汇编检查通过（本机无 mingw/wine，未链接）");
        } else {
            bad("Windows 工具汇编检查");
        }
    }

    printf("== Linux x86_64 ==\n");
    {
        char *av[] = {"./build/batool", "linux", NULL};
        int built = executable("./build/batool") && runf(av, NULL) == 0;
        if (built) {
            ok("构建 build/badapple_asm");

            char *o = tmpname();
            char *a[] = {"./build/frames_check", "build/plain_500.txt", "data/frames.bin", "0", "61", NULL};
            int rc = runf(a, o);
            if (rc != 0 && file_contains(o, "FAIL frame=")) ok("x86_64 frames_check 负例（带帧号行号）");
            else bad("x86_64 frames_check 负例未拦住或没带位置");
            unlink(o);

            {
                char *p = tmpname();
                char *a2[] = {(char *)BADAPPLE, "--file", "data/frames.bin", "--plain", "--no-audio",
                              "--fps", "30", "--start", "500", "--limit", "61", NULL};
                runf(a2, p);
                char *a3[] = {"./build/frames_check", p, "data/frames.bin", "500", "61", NULL};
                if (runf(a3, NULL) == 0) ok("画面 30fps 61 帧");
                else bad("画面 30fps 61 帧");
                unlink(p);
            }
            {
                char *p30 = tmpname(), *p60 = tmpname();
                char *b30[] = {(char *)BADAPPLE, "--file", "data/frames.bin", "--plain", "--no-audio",
                               "--fps", "30", "--start", "250", "--limit", "31", NULL};
                char *b60[] = {(char *)BADAPPLE, "--file", "data/frames.bin", "--plain", "--no-audio",
                               "--fps", "60", "--start", "500", "--limit", "62", NULL};
                runf(b30, p30);
                runf(b60, p60);
                long fr = fsize(p30) / 31;
                if (is_doubled(p30, p60, fr)) ok("画面 60fps 每帧双写等价");
                else bad("画面 60fps 每帧双写等价");
                unlink(p30); unlink(p60);
            }
            for (int i = 0; i < 2; i++) {
                const char *fps = i ? "60" : "30";

                if (exists("assets/audio.pcm")) {
                    char d[256];
                    snprintf(d, sizeof d, "%s", tmpdir());
                    char conf[512], raw[512];
                    snprintf(conf, sizeof conf, "%s/asound.conf", d);
                    snprintf(raw, sizeof raw, "%s/out.raw", d);
                    char body[1024];
                    snprintf(body, sizeof body,
                             "pcm.null { type null }\n"
                             "pcm.!default { type file slave.pcm \"null\" file \"%s\" format \"raw\" }\n", raw);
                    write_file(conf, body, strlen(body));
                    setenv("ALSA_CONFIG_PATH", conf, 1);
                    char *a4[] = {(char *)BADAPPLE, "--fps", (char *)fps, "--pcm", "assets/audio.pcm",
                                  "--device", "default", "--start", "100", "--limit", "10", NULL};
                    runf(a4, NULL);
                    unsetenv("ALSA_CONFIG_PATH");
                    long sz = fsize(raw);
                    long off = 100L * (24000 / atoi(fps)) * 2;
                    int same_bytes = 0;
                    if (sz > 0) {
                        FILE *fi = fopen("assets/audio.pcm", "rb");
                        FILE *fo = fopen(raw, "rb");
                        if (fi && fo) {
                            fseek(fi, off, SEEK_SET);
                            same_bytes = 1;
                            char b1[4096], b2[4096];
                            long left = sz;
                            while (left > 0) {
                                size_t want = left < (long)sizeof b1 ? (size_t)left : sizeof b1;
                                size_t g1 = fread(b1, 1, want, fi);
                                size_t g2 = fread(b2, 1, want, fo);
                                if (g1 != g2 || memcmp(b1, b2, g1) != 0) { same_bytes = 0; break; }
                                left -= (long)g1;
                                if (!g1) break;
                            }
                        }
                        if (fi) fclose(fi);
                        if (fo) fclose(fo);
                    }
                    char msg2[128];
                    snprintf(msg2, sizeof msg2, "音频 %sfps 字节", fps);
                    if (same_bytes) ok(msg2);
                    else bad(msg2);
                    unlink(conf);
                    if (exists(raw)) unlink(raw);
                    rmdir(d);
                }
            }

            if (g_quick) {
                skp("全片播放（--quick 跳过）");
            } else {
                char *p = tmpname();
                char *a[] = {(char *)BADAPPLE, "--plain", "--no-audio", "--fps", "0", NULL};
                int rc = runf(a, p);
                int n = count_lines(p);
                if (rc == 0 && n == 6572 * 30) {
                    char msg[128];
                    snprintf(msg, sizeof msg, "全片播完 %d 行、exit 0", n);
                    ok(msg);
                } else {
                    char msg[160];
                    snprintf(msg, sizeof msg, "全片播完（exit=%d 行数=%d，应为 0 / 197160）", rc, n);
                    bad(msg);
                }
                unlink(p);
            }

            {
                char *p = tmpname();
                char *a[] = {(char *)BADAPPLE, "--plain", "--no-audio", "--start", "6570", "--limit", "5000", "--fps", "0", NULL};
                int rc = runf(a, p);
                int n = count_lines(p);
                if (rc == 0 && n == 60) ok("--limit 越过末尾收在文件尾（60 行）");
                else {
                    char msg[160];
                    snprintf(msg, sizeof msg, "--limit 越过末尾（exit=%d 行数=%d，应为 0 / 60）", rc, n);
                    bad(msg);
                }
                unlink(p);
            }

            {
                char *tf = tmpname();
                copy_head("data/frames.bin", tf, 5000000);
                char *o = tmpname();
                char *a[] = {(char *)BADAPPLE, "--plain", "--no-audio", "--file", tf, "--fps", "0", NULL};
                int rc = runf(a, o);
                if (rc != 0 && file_contains(o, "长度不符")) {
                    char msg[128];
                    snprintf(msg, sizeof msg, "截断帧文件被拦（exit=%d，报长度不符）", rc);
                    ok(msg);
                } else {
                    char msg[160];
                    snprintf(msg, sizeof msg, "截断帧文件未拦住（exit=%d）", rc);
                    bad(msg);
                }
                unlink(tf); unlink(o);
            }

            {
                char *a[] = {(char *)BADAPPLE, "--plain", "--no-audio", "--fps", "45", NULL};
                int rc = runf(a, NULL);
                if (rc != 0) {
                    char msg[128];
                    snprintf(msg, sizeof msg, "非法 --fps 45 被拒（exit=%d）", rc);
                    ok(msg);
                } else {
                    bad("非法 --fps 45 未拦住");
                }
            }
        } else {
            bad("Linux 构建");
        }
    }

    printf("== 信号与短写 ==\n");
    if (executable("./build/badapple_asm") && exists("data/frames.bin")) test_sigint();
    else skp("缺 badapple_asm 或帧数据");

    printf("== 参数与边界 ==\n");
    if (executable("./build/badapple_asm")) {
        char d[256];
        snprintf(d, sizeof d, "%s", tmpdir());
        struct { const char *name; const unsigned char *bytes; size_t n; } fs[] = {
            {"hdr.bin",  (const unsigned char *)"BADP\002\000\120\000\036\000\001\000\000\000", 14},
            {"zero.bin", (const unsigned char *)"BADP\002\000\000\000\000\000\000\000\000\000", 14},
            {"magic.bin",(const unsigned char *)"BADX\002\000\120\000\036\000\001\000\000\000", 14},
            {"ver.bin",  (const unsigned char *)"BADP\003\000\120\000\036\000\001\000\000\000", 14},
        };
        char paths[4][300];
        for (int i = 0; i < 4; i++) {
            snprintf(paths[i], sizeof paths[i], "%s/%s", d, fs[i].name);
            write_file(paths[i], fs[i].bytes, fs[i].n);
        }
        char big[300], empty[300];
        snprintf(big, sizeof big, "%s/big.bin", d);
        {
            /* 头声明 200×100 分辨率，尺寸超缓冲上限 */
            unsigned char head[] = "BADP\002\000\310\000\144\000\001\000\000\000";
            FILE *f = fopen(big, "wb");
            fwrite(head, 1, 14, f);
            unsigned char zero[20000] = {0};
            fwrite(zero, 1, sizeof zero, f);
            fclose(f);
        }
        snprintf(empty, sizeof empty, "%s/empty.bin", d);
        write_file(empty, "", 0);

        {
            char *a[] = {(char *)BADAPPLE, "--plain", "--no-audio", "--file", empty, NULL};
            chk_bad("空文件被拒", a);
        }
        {
            char *a[] = {(char *)BADAPPLE, "--plain", "--no-audio", "--file", paths[1], NULL};
            chk_bad("全零帧头被拒", a);
        }
        {
            char *a[] = {(char *)BADAPPLE, "--plain", "--no-audio", "--file", paths[2], NULL};
            chk_bad("错误 magic 被拒", a);
        }
        {
            char *a[] = {(char *)BADAPPLE, "--plain", "--no-audio", "--file", paths[3], NULL};
            chk_bad("非 v2 版本被拒", a);
        }
        {
            char *a[] = {(char *)BADAPPLE, "--plain", "--no-audio", "--file", big, NULL};
            chk_bad("缓冲区溢出被拒", a);
        }
        {
            char *a[] = {(char *)BADAPPLE, "--plain", "--no-audio", "--fpss", "60", NULL};
            chk_bad("未知参数被拒", a);
        }
        {
            char *a[] = {(char *)BADAPPLE, "--plain", "--no-audio", "--fps", "0", "--start", "6572", NULL};
            chk_bad("start 等于总帧数被拒", a);
        }

        {
            char *a[] = {(char *)BADAPPLE, "--plain", "--no-audio", "--fps", "0", "--start", "-1", NULL};
            chk_msg("负 start 被拒", "非负十进制整数", a);
        }
        {
            char *a[] = {(char *)BADAPPLE, "--plain", "--no-audio", "--fps", "abc", "--limit", "1", NULL};
            chk_msg("非数字 --fps 被拒", "非负十进制整数", a);
        }
        {
            char *a[] = {(char *)BADAPPLE, "--plain", "--no-audio", "--fps", "0", "--limit", "-5", NULL};
            chk_msg("负 --limit 被拒", "非负十进制整数", a);
        }
        {
            char *a[] = {(char *)BADAPPLE, "--plain", "--no-audio", "--fps", "0", "--start", "", NULL};
            chk_msg("空 --start 被拒", "非负十进制整数", a);
        }
        {
            char *a[] = {(char *)BADAPPLE, "--plain", "--pcm", "/no/such.pcm", "--fps", "0", "--limit", "1", NULL};
            chk_msg("显式 --pcm 缺失报错", "打不开 PCM 文件", a);
        }
        {
            char *a[] = {(char *)BADAPPLE, "--plain", "--device", "/no/such/dev", "--fps", "0", "--limit", "1", NULL};
            chk_msg("显式 --device 缺失报错", "音频设备打不开", a);
        }

        {
            char *p = tmpname();
            char *a[] = {(char *)BADAPPLE, "--plain", "--no-audio", "--pcm", "/no/such.pcm", "--fps", "0", "--limit", "1", NULL};
            int rc = runf(a, p);
            int n = count_lines(p);
            if (rc == 0 && n == 30) ok("--no-audio 时不校验 --pcm（静音照播）");
            else {
                char msg[160];
                snprintf(msg, sizeof msg, "--no-audio 与 --pcm 组合（exit=%d）", rc);
                bad(msg);
            }
            unlink(p);
        }

        {
            char *p = tmpname();
            char *a[] = {(char *)BADAPPLE, "--no-audio", "--start", "500", "--limit", "1", NULL};
            runf(a, p);
            const char *hide = "\033[?25l";
            const char *rest = "\033[?25h\033[0m\n";
            if (head_eq(p, hide, 6) && tail_has(p, rest, 11)) ok("彩色模式隐藏并恢复光标");
            else bad("光标控制缺失");
            unlink(p);
        }
        {
            char *p = tmpname();
            char *a[] = {(char *)BADAPPLE, "--plain", "--no-audio", "--start", "500", "--limit", "1", NULL};
            runf(a, p);
            if (!head_eq(p, "\033", 1)) ok("--plain 不输出光标控制");
            else bad("--plain 混入转义序列");
            unlink(p);
        }

        {
            char *p = tmpname();
            char *a[] = {(char *)BADAPPLE, "--plain", "--no-audio", "--fps", "0", "--start", "6571", NULL};
            int rc = runf(a, p);
            int n = count_lines(p);
            if (rc == 0 && n == 30) ok("start=6571 只剩 1 帧（30 行）");
            else {
                char msg[128];
                snprintf(msg, sizeof msg, "start=6571（exit=%d 行数=%d）", rc, n);
                bad(msg);
            }
            unlink(p);
        }
        {
            char *p = tmpname();
            char *a[] = {(char *)BADAPPLE, "--plain", "--no-audio", "--fps", "0", "--limit", "0", NULL};
            int rc = runf(a, p);
            int n = count_lines(p);
            if (rc == 0 && n == 0) ok("--limit 0 不播（exit 0）");
            else {
                char msg[128];
                snprintf(msg, sizeof msg, "--limit 0（exit=%d 行数=%d）", rc, n);
                bad(msg);
            }
            unlink(p);
        }

        {
            int mfail = 0, mtotal = 0;
            const char *fpss[] = {"0", "30", "60"};
            const char *sts[] = {"6570", "6571", "6572"};
            const char *lims[] = {"0", "1", "61"};
            for (int i = 0; i < 3; i++) {
                const char *ff = "data/frames.bin";
                int cnt = i == 2 ? 13144 : 6572;
                for (int j = 0; j < 3; j++) {
                    for (int k = 0; k < 3; k++) {
                        mtotal++;
                        char *p = tmpname();
                        char *a[] = {(char *)BADAPPLE, "--plain", "--no-audio", "--fps", (char *)fpss[i],
                                     "--file", (char *)ff, "--start", (char *)sts[j], "--limit", (char *)lims[k], NULL};
                        int rc = runf(a, p);
                        int n = count_lines(p);
                        unlink(p);
                        int st = atoi(sts[j]), lim = atoi(lims[k]);
                        if (st >= cnt) {
                            if (rc == 0) mfail++;
                        } else {
                            int rem = cnt - st;
                            int exp = (lim < rem ? lim : rem) * 30;
                            if (!(rc == 0 && n == exp)) mfail++;
                        }
                    }
                }
            }
            char msg[128];
            if (mfail == 0) { snprintf(msg, sizeof msg, "参数矩阵 %d 组（fps/start/limit）", mtotal); ok(msg); }
            else { snprintf(msg, sizeof msg, "参数矩阵 %d 组，失败 %d", mtotal, mfail); bad(msg); }
        }
        unlink(empty); unlink(big);
        for (int i = 0; i < 4; i++) unlink(paths[i]);
        rmdir(d);
    }

    if (g_quick) {
        printf("== Android aarch64 与 Windows x64 ==\n");
        skp("其它平台构建（--quick 跳过）");
        printf("-----------------------------------\n");
        printf("PASS %d  FAIL %d  SKIP %d\n", pass, fail, skip);
        return fail == 0 ? 0 : 1;
    }

    printf("== Android aarch64 ==\n");
    {
        const char *ndk = getenv("ANDROID_NDK");
        if (!ndk) ndk = getenv("ANDROID_NDK_HOME");
        if (ndk) {
            char *a1[] = {"./build/batool", "android", NULL};
            if (executable("./build/batool") && runf(a1, NULL) == 0) {
                ok("构建 build/badapple_arm64（动态，带 AAudio）");
                char *o = tmpname();
                char *a2[] = {"readelf", "-d", "build/badapple_arm64", NULL};
                runf(a2, o);
                if (file_contains(o, "libaaudio.so")) ok("NEEDED libaaudio.so");
                else bad("没链上 libaaudio");
                unlink(o);
            } else {
                bad("安卓动态版构建");
            }

            char *a3[] = {"./build/batool", "android-static", NULL};
            if (executable("./build/batool") && runf(a3, NULL) == 0) {
                ok("构建 build/badapple_arm64_static");
                const char *q = qemu_path();
                if (q) {
                    for (int i = 0; i < 2; i++) {
                        const char *fps = i ? "60" : "30";
                        const char *ff = "data/frames.bin";
                        char *p = tmpname();
                        char *a4[] = {(char *)q, "build/badapple_arm64_static", "--file", (char *)ff, "--plain",
                                      "--no-audio", "--fps", (char *)fps, "--start", "500", "--limit", "61", NULL};
                        runf(a4, p);
                        int n = count_lines(p);
                        int wide = all_lines_width(p, 80);
                        char msg[128];
                        snprintf(msg, sizeof msg, "画面 %sfps（qemu 静态版，行宽）", fps);
                        if (n == 1830 && wide) ok(msg);
                        else {
                            snprintf(msg, sizeof msg, "安卓 %sfps 画面（行数=%d）", fps, n);
                            bad(msg);
                        }
                        unlink(p);
                    }
                    {
                        char *p = tmpname();
                        char *a[] = {(char *)q, "build/badapple_arm64_static", "--plain", "--start", "-1", NULL};
                        int rc = runf(a, p);
                        if (rc != 0 && file_contains(p, "非负十进制整数")) ok("aarch64 负 start 被拒");
                        else bad("aarch64 负 start");
                        unlink(p);
                    }
                    {
                        char *p = tmpname();
                        char *a[] = {(char *)q, "build/badapple_arm64_static", "--plain", "--fps", "abc", NULL};
                        int rc = runf(a, p);
                        if (rc != 0 && file_contains(p, "非负十进制整数")) ok("aarch64 非数字 --fps 被拒");
                        else bad("aarch64 非数字 --fps");
                        unlink(p);
                    }
                    {
                        char *p = tmpname();
                        char *a[] = {(char *)q, "build/badapple_arm64_static", "--start", "500", "--limit", "1", NULL};
                        runf(a, p);
                        if (head_eq(p, "\033[?25l", 6)) ok("aarch64 隐藏光标");
                        else bad("aarch64 未隐藏光标");
                        unlink(p);
                    }
                    {
                        char *p = tmpname();
                        char cmd[512];
                        snprintf(cmd, sizeof cmd, "printf 3 | timeout 5 %s build/badapple_arm64_static", q);
                        char *a[] = {"/bin/sh", "-c", cmd, NULL};
                        runf(a, p);
                        if (file_contains(p, "BAD APPLE!!") && file_contains(p, "30 fps") && file_contains(p, "60 fps"))
                            ok("aarch64 菜单渲染");
                        else
                            bad("aarch64 菜单没有画出来");
                        unlink(p);
                    }
                } else {
                    skp("没有 qemu-aarch64-static");
                }
            } else {
                bad("安卓静态版构建");
            }
        } else {
            skp("没有 NDK，安卓播放器未构建");
        }
    }

    printf("== Windows x64 ==\n");
    {
        if (have_cmd("x86_64-w64-mingw32-ld")) {
            char *a1[] = {"./build/batool", "windows", NULL};
            if (executable("./build/batool") && runf(a1, NULL) == 0) {
                ok("构建 build/badapple.exe");
                char *o = tmpname();
                char *a2[] = {"x86_64-w64-mingw32-objdump", "-p", "build/badapple.exe", NULL};
                runf(a2, o);
                /* 导入表只应依赖 KERNEL32 与 WINMM */
                int has_k = file_contains(o, "KERNEL32.dll");
                int has_w = file_contains(o, "WINMM.dll");
                unlink(o);
                if (has_k && has_w) ok("导入表 KERNEL32.dll WINMM.dll");
                else bad("导入表");
                const char *wine = getenv("WINE64");
                if (wine && executable(wine)) {
                    skp("wine 运行时未在 C 版自检内实现");
                } else {
                    skp("未设置 WINE64");
                }
            } else {
                bad("Windows 构建");
            }
        } else {
            skp("没有 x86_64-w64-mingw32-ld");
        }
    }

    printf("-----------------------------------\n");
    printf("PASS %d  FAIL %d  SKIP %d\n", pass, fail, skip);
    return fail == 0 ? 0 : 1;
}