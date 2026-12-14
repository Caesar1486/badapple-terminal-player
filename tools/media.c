/* media.c — 素材预处理三件套，替代 make_pcm.sh / make_frames.sh / extract_frames.sh
 *
 * 分工说明：构建链（编译、打包、素材下载与校验）在 asm/batool 内用纯汇编实现；
 * 这里绕不开外部 ffmpeg 进程与管道编排，用 C 写更短、更可靠，故保留 C。
 *
 * 构建：cc -O2 -o build/media tools/media.c
 * 用法：
 *   build/media make_pcm [帧率档]
 *   build/media make_frames <视频> [宽] [高] [帧数]
 *   build/media extract_frames <序列> [宽] [高] [帧数] [帧率]
 *
 * 三个命令的产物与对应 .sh 脚本逐字节一致，命令行互操作性保持原样。
 */
#define _POSIX_C_SOURCE 200809L
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>
#include <sys/types.h>
#include <sys/stat.h>

#define DIE(...)                     \
    do {                             \
        fprintf(stderr, __VA_ARGS__); \
        fputc('\n', stderr);         \
        exit(1);                     \
    } while (0)

static int run(char *const argv[])
{
    pid_t pid = fork();
    if (pid < 0)
        DIE("fork 失败: %s", strerror(errno));
    if (pid == 0) {
        execvp(argv[0], argv);
        _exit(127);
    }
    int st = 0;
    while (waitpid(pid, &st, 0) < 0) {
        if (errno != EINTR)
            DIE("waitpid 失败: %s", strerror(errno));
    }
    return WIFEXITED(st) ? WEXITSTATUS(st) : 128 + WTERMSIG(st);
}

/* frames_pack 先 fstat 再整块 mmap，只吃常规文件，不能接管道；
 * 所以 rawvideo 先落临时文件，再交给 frames_pack。原 .sh 的管道写法在这套
 * 工具上实际跑不通，这里是有意修正，产物格式不变。 */
static int decode_to_raw(char *const a[], const char *raw)
{
    char *argv2[24];
    int k = 0;
    while (a[k]) {
        argv2[k] = a[k];
        k++;
    }
    argv2[k - 1] = (char *)raw; /* 末尾的 "-" 换成临时文件名 */
    argv2[k] = NULL;
    return run(argv2);
}

static const char *arg_or(int argc, char **argv, int i, const char *def)
{
    return (argc > i && argv[i] && *argv[i]) ? argv[i] : def;
}

static int cmd_make_pcm(int argc, char **argv)
{
    const char *fps = arg_or(argc, argv, 2, "30");
    char in[512], out[512];
    snprintf(in, sizeof in, "assets/audio_%s.mp3", fps);
    snprintf(out, sizeof out, "assets/audio_%s.pcm", fps);

    char *a[] = {"ffmpeg", "-y", "-v", "error", "-i", in,
                 "-f", "s16le", "-ac", "1", "-ar", "24000", out, NULL};
    if (run(a) != 0)
        DIE("ffmpeg 转码失败: %s", in);

    char *b[] = {"ls", "-l", out, NULL};
    run(b);
    return 0;
}

static int frames_common(const char *src,
                         const char *w, const char *h, const char *n,
                         const char *framerate)
{
    char vf[256];
    snprintf(vf, sizeof vf, "scale=%s:%s:flags=area,format=gray", w, h);

    char *a[20];
    int k = 0;
    a[k++] = "ffmpeg";
    a[k++] = "-y";
    a[k++] = "-v";
    a[k++] = "error";
    if (framerate) {
        a[k++] = "-framerate";
        a[k++] = (char *)framerate;
    }
    a[k++] = "-i";
    a[k++] = (char *)src;
    a[k++] = "-vf";
    a[k++] = vf;
    a[k++] = "-f";
    a[k++] = "rawvideo";
    a[k++] = "-pix_fmt";
    a[k++] = "gray";
    a[k++] = "-";
    a[k] = NULL;

    char raw[] = "/tmp/badapple-rawvideo-XXXXXX";
    int tfd = mkstemp(raw);
    if (tfd < 0)
        DIE("创建临时文件失败: %s", strerror(errno));
    close(tfd);

    if (decode_to_raw(a, raw) != 0) {
        unlink(raw);
        DIE("ffmpeg 解码失败（源: %s）", src);
    }

    char *b[] = {"build/frames_pack", raw, "data/frames.bin",
                 (char *)w, (char *)h, (char *)n, NULL};
    int prc = run(b);
    unlink(raw);
    if (prc != 0)
        DIE("生成 data/frames.bin 失败（源: %s）", src);

    char *c[] = {"build/frames60", "data/frames.bin", "data/frames60.bin", NULL};
    if (run(c) != 0)
        DIE("生成 data/frames60.bin 失败");

    printf("data/frames.bin %sx%s %s 帧；data/frames60.bin 同步生成\n", w, h, n);
    return 0;
}

static int cmd_make_frames(int argc, char **argv)
{
    if (argc < 3 || !argv[2] || !*argv[2])
        DIE("用法: build/media make_frames 源视频 [宽] [高] [帧数]");
    return frames_common(argv[2],
                         arg_or(argc, argv, 3, "80"),
                         arg_or(argc, argv, 4, "30"),
                         arg_or(argc, argv, 5, "6572"), NULL);
}

static int cmd_extract_frames(int argc, char **argv)
{
    if (argc < 3 || !argv[2] || !*argv[2])
        DIE("用法: build/media extract_frames 序列 [宽] [高] [帧数] [帧率]");
    return frames_common(argv[2],
                         arg_or(argc, argv, 3, "80"),
                         arg_or(argc, argv, 4, "30"),
                         arg_or(argc, argv, 5, "6572"),
                         arg_or(argc, argv, 6, "30"));
}

int main(int argc, char **argv)
{
    if (argc < 2)
        DIE("用法: build/media {make_pcm|make_frames|extract_frames} ...");
    if (!strcmp(argv[1], "make_pcm"))
        return cmd_make_pcm(argc, argv);
    if (!strcmp(argv[1], "make_frames"))
        return cmd_make_frames(argc, argv);
    if (!strcmp(argv[1], "extract_frames"))
        return cmd_extract_frames(argc, argv);
    DIE("未知子命令: %s（可用: make_pcm / make_frames / extract_frames）", argv[1]);
}