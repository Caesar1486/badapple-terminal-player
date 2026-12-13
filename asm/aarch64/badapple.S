// badapple.S —— Bad Apple!! 终端字符播放器（Android aarch64 / Termux）
// 构建: ANDROID_NDK=<ndk> bash tools/build_asm.sh android（AAudio 有声）/ android-static（无声）
// 参数: --fps 30|60  --start N  --limit N  --plain  --file BIN
// 依赖: AAudio（Android 8.0 起）；static 版仅画面
    .set SYS_openat,        56
    .set SYS_close,         57
    .set SYS_ioctl,         29
    .set SYS_write,         64
    .set SYS_fstat,         80
    .set SYS_exit,          93
    .set SYS_clock_gettime, 113
    .set SYS_nanosleep,     115
    .set SYS_mmap,          222

    .set AT_FDCWD,          -100
    .set O_RDONLY,          0
    .set PROT_READ,         1
    .set MAP_PRIVATE,       2
    .set CLOCK_MONOTONIC,   1

    .section .rodata
def_path:
    .asciz "data/frames.bin"
s_clear:
    .byte 27,'[','2','J',27,'[','H'
s_clear_len = . - s_clear
s_hide:
    .byte 27,'[','?','2','5','l'
s_hide_len = . - s_hide
s_show:
    .byte 27,'[','?','2','5','h'
s_show_len = . - s_show
s_restore:
    .byte 27,'[','?','2','5','h',27,'[','0','m',10
s_restore_len = . - s_restore
s_err_open:
    .ascii "打不开帧数据文件\n"
s_err_open_len = . - s_err_open
s_err_fmt:
    .ascii "帧数据格式不对（需要 BADP v2）\n"
s_err_fmt_len = . - s_err_fmt
s_err_size_pre:  .ascii "帧文件长度不符：期望 "
s_err_size_pre_len = . - s_err_size_pre
s_err_size_mid:  .ascii "，实际 "
s_err_size_mid_len = . - s_err_size_mid
s_err_nl:  .ascii "\n"
s_err_nl_len = . - s_err_nl
s_err_fps: .ascii "fps 只能是 30、60 或 0\n"
s_err_fps_len = . - s_err_fps
s_err_start_pre: .ascii "起始帧超出总帧数："
s_err_start_pre_len = . - s_err_start_pre
s_err_start_mid: .ascii "，共 "
s_err_start_mid_len = . - s_err_start_mid
s_err_start_post: .ascii " 帧\n"
s_err_start_post_len = . - s_err_start_post
s_usage:
    .ascii "用法: ./badapple_asm [--fps N] [--start F] [--limit N] [--plain] [--file 路径]\n"
s_usage_len = . - s_usage

shade_third:
    .byte 0x91,0x92,0x88          // ░ ▒ █ 的 UTF-8 第三字节
esc_col:
    .byte 27,'[','3','8',';','2',';',0

o_file:  .asciz "--file"
o_fps:   .asciz "--fps"
o_start: .asciz "--start"
o_limit: .asciz "--limit"
o_plain: .asciz "--plain"
o_help:  .asciz "--help"
def_pcm:   .asciz "assets/audio.pcm"
def_frames60: .asciz "data/frames60.bin"

    .section .rodata
gh1:
    .ascii "xXnx"
gh2:
    .ascii "nt+n"
gh3:
    .ascii "+t:+"
gh4:
    .ascii ":.-:"
gh5:
    .ascii ".`'."
glyph_lut:
    .byte 32,32,32,46,46,46,46,39,39,39,39,96,96,96,96,96
    .byte 94,94,94,94,34,34,34,34,34,44,44,44,44,58,58,58
    .byte 58,59,59,59,59,59,73,73,73,73,108,108,108,108,108,33
    .byte 33,33,33,105,105,105,105,126,126,126,126,126,43,43,43,43
    .byte 95,95,95,95,95,45,45,45,45,63,63,63,63,93,93,93
    .byte 93,93,91,91,91,91,125,125,125,125,125,123,123,123,123,49
    .byte 49,49,49,41,41,41,41,41,40,40,40,40,124,124,124,124
    .byte 124,92,92,92,92,47,47,47,47,116,116,116,116,116,102,102
    .byte 102,102,106,106,106,106,106,114,114,114,114,120,120,120,120,110
    .byte 110,110,110,110,117,117,117,117,118,118,118,118,118,99,99,99
    .byte 99,122,122,122,122,88,88,88,88,88,89,89,89,89,85,85
    .byte 85,85,85,74,74,74,74,67,67,67,67,76,76,76,76,76
    .byte 81,81,81,81,48,48,48,48,48,79,79,79,79,90,90,90
    .byte 90,109,109,109,109,109,119,119,119,119,113,113,113,113,113,112
    .byte 112,112,112,100,100,100,100,98,98,98,98,98,107,107,107,107
    .byte 104,104,104,104,104,97,97,97,97,111,111,111,111,42,42,42
color_lut:
    .byte 59,10,10, 122,31,31, 181,70,46, 217,130,74, 232,176,106, 242,217,168, 251,243,226
hud_fill_col:
    .ascii "\033[38;2;232;176;106m"
hud_empty_col:
    .ascii "\033[38;2;74;42;30m"
hud_on:
    .byte 0xE2,0x94,0x81
hud_off:
    .byte 0xE2,0x94,0x80
esc_fg:
    .ascii "\033[38;2;251;243;226m"
s_splash: .ascii "\x1b[2J\x1b[H\x1b[38;2;244;223;182m  BAD APPLE!!\x1b[0m\n\n  3:39   6572 帧   80×30\n  ----------------------\n  正在播放  ...\n"
s_splash_len = . - s_splash


s_title: .ascii "\x1b[38;2;251;243;226mBAD APPLE!!\x1b[0m\n3:39   6572 帧   80×30\n\x1b[38;2;181;70;46m----------------------\x1b[0m\n\n"
s_title_len = . - s_title
s_mark:  .ascii "> "
s_blank: .ascii "  "
s_o1: .ascii "1  30 fps\n"
s_o1_len = . - s_o1
s_o2: .ascii "2  60 fps\n"
s_o2_len = . - s_o2
s_o3: .ascii "3  退出\n"
s_o3_len = . - s_o3
s_footer: .ascii "\n↑ ↓ 选择    Enter 开始\n"
s_footer_len = . - s_footer

.section .bss
    .align 6
outbuf:   .skip 262144
lut:      .skip 768
scratch:  .skip 64
statbuf:  .skip 160
ts:       .skip 16
req:      .skip 16
g_path:   .skip 8
g_fps:    .skip 4
g_file_set: .skip 4
g_start:  .skip 4
g_limit:  .skip 4
g_end:    .skip 4
g_cur:    .skip 4
g_plain:  .skip 4
g_w:      .skip 4
g_h:      .skip 4
g_count:  .skip 4
g_fsz:    .skip 4
g_base:   .skip 8
.balign 8
g_size:   .skip 8
g_expect: .skip 8
g_interval: .skip 8
g_t0:     .skip 8
g_pcm_base: .skip 8
g_pcm_len:  .skip 8
g_pcm_pos:  .skip 8
g_chunk:    .skip 4
g_audio:    .skip 4
g_stream:   .skip 8
g_builder:  .skip 8
menu_key:   .skip 8
g_ow:       .skip 4
g_oh:       .skip 4
g_top:      .skip 4
g_smooth:   .skip 4
winsize:    .skip 8
g_last_rows: .skip 4
g_last_cols: .skip 4
g_lum:      .skip 8192
g_colmap:   .skip 80
g_src_chunk: .skip 4
.align 6
audiobuf:   .skip 8192
g_rowmap:   .skip 96
g_retry:    .skip 4
g_audio_ready: .skip 4
sigact:     .skip 32
menu_sel:   .skip 4
menu_term:  .skip 64
menu_raw:   .skip 64

    .text
    .global _start
_start:
    ldr x0, [sp]                 // argc
    add x1, sp, #8               // argv

    adrp x2, def_path
    add  x2, x2, :lo12:def_path
    adrp x3, g_path
    add  x3, x3, :lo12:g_path
    str  x2, [x3]
    adrp x2, g_fps
    add  x2, x2, :lo12:g_fps
    mov  w3, #30
    str  w3, [x2]
    adrp x2, g_limit
    add  x2, x2, :lo12:g_limit
    mov  w3, #0x7fff
    movk w3, #0xffff, lsl #16
    str  w3, [x2]
    mov  x19, x0                 // argc
    mov  x20, x1                 // argv
    mov  x21, #1                 // i

parse_loop:
    cmp  x21, x19
    b.ge parse_done
    ldr  x22, [x20, x21, lsl #3]
    adrp x0, o_file
    add  x0, x0, :lo12:o_file
    mov  x1, x22
    bl   streq
    cbnz w0, opt_file
    adrp x0, o_fps
    add  x0, x0, :lo12:o_fps
    mov  x1, x22
    bl   streq
    cbnz w0, opt_fps
    adrp x0, o_start
    add  x0, x0, :lo12:o_start
    mov  x1, x22
    bl   streq
    cbnz w0, opt_start
    adrp x0, o_limit
    add  x0, x0, :lo12:o_limit
    mov  x1, x22
    bl   streq
    cbnz w0, opt_limit
    adrp x0, o_plain
    add  x0, x0, :lo12:o_plain
    mov  x1, x22
    bl   streq
    cbnz w0, opt_plain
    adrp x0, o_help
    add  x0, x0, :lo12:o_help
    mov  x1, x22
    bl   streq
    cbnz w0, usage
    b    next_arg

opt_file:
    add  x21, x21, #1
    cmp  x21, x19
    b.ge usage
    ldr  x0, [x20, x21, lsl #3]
    adrp x1, g_path
    add  x1, x1, :lo12:g_path
    str  x0, [x1]
    mov  w2, #1
    adrp x3, g_file_set
    add  x3, x3, :lo12:g_file_set
    str  w2, [x3]
    b    next_arg
opt_fps:
    add  x21, x21, #1
    cmp  x21, x19
    b.ge usage
    ldr  x0, [x20, x21, lsl #3]
    bl   atoi
    adrp x1, g_fps
    add  x1, x1, :lo12:g_fps
    str  w0, [x1]
    b    next_arg
opt_start:
    add  x21, x21, #1
    cmp  x21, x19
    b.ge usage
    ldr  x0, [x20, x21, lsl #3]
    bl   atoi
    adrp x1, g_start
    add  x1, x1, :lo12:g_start
    str  w0, [x1]
    b    next_arg
opt_limit:
    add  x21, x21, #1
    cmp  x21, x19
    b.ge usage
    ldr  x0, [x20, x21, lsl #3]
    bl   atoi
    adrp x1, g_limit
    add  x1, x1, :lo12:g_limit
    str  w0, [x1]
    b    next_arg
opt_plain:
    adrp x0, g_plain
    add  x0, x0, :lo12:g_plain
    mov  w1, #1
    str  w1, [x0]
next_arg:
    add  x21, x21, #1
    b    parse_loop

parse_done:
    ldr  x9, [sp]
    cmp  x9, #1
    b.ne 8f
    bl   show_menu
8:  adrp x0, g_fps
    ldr  w0, [x0, :lo12:g_fps]
    cbz  w0, 81f
    cmp  w0, #30
    b.eq 81f
    cmp  w0, #60
    b.eq 81f
    b    err_fps
81:
    adrp x3, g_file_set
    add  x3, x3, :lo12:g_file_set
    ldr  w3, [x3]
    cbnz w3, 9f
    adrp x3, g_fps
    add  x3, x3, :lo12:g_fps
    ldr  w3, [x3]
    cmp  w3, #60
    b.lo 9f
    adrp x3, def_frames60
    add  x3, x3, :lo12:def_frames60
    adrp x0, g_path
    add  x0, x0, :lo12:g_path
    str  x3, [x0]
9:
    adrp x0, g_path
    add  x0, x0, :lo12:g_path
    ldr  x1, [x0]
    mov  x0, #AT_FDCWD
    mov  x2, #O_RDONLY
    mov  x3, #0
    mov  x8, #SYS_openat
    svc  #0
    cmp  x0, #0
    b.lt err_open
    mov  x19, x0                 // fd

    mov  x0, x19
    adrp x1, statbuf
    add  x1, x1, :lo12:statbuf
    mov  x8, #SYS_fstat
    svc  #0
    cmp  x0, #0
    b.lt err_open
    adrp x1, statbuf
    add  x1, x1, :lo12:statbuf
    ldr  x1, [x1, #48]           // st_size
    adrp x0, g_size
    add  x0, x0, :lo12:g_size
    str  x1, [x0]

    mov  x0, #0
    mov  x2, #PROT_READ
    mov  x3, #MAP_PRIVATE
    mov  x4, x19
    mov  x5, #0
    mov  x8, #SYS_mmap
    svc  #0
    tbnz x0, #63, err_open
    mov  x19, x0                 // 映射基址

    adrp x0, g_base
    add  x0, x0, :lo12:g_base
    str  x19, [x0]

    // 校验头
    ldr  w0, [x19]
    mov  w1, #0x4142
    movk w1, #0x5044, lsl #16    // "BADP"
    cmp  w0, w1
    b.ne err_fmt
    ldrh w0, [x19, #4]
    cmp  w0, #2
    b.ne err_fmt
    ldrh w0, [x19, #6]
    adrp x1, g_w
    add  x1, x1, :lo12:g_w
    str  w0, [x1]
    ldrh w0, [x19, #8]
    adrp x1, g_h
    add  x1, x1, :lo12:g_h
    str  w0, [x1]
    ldr  w0, [x19, #10]
    adrp x1, g_count
    add  x1, x1, :lo12:g_count
    str  w0, [x1]
    adrp x1, g_w
    add  x1, x1, :lo12:g_w
    ldr  w2, [x1]
    adrp x1, g_h
    add  x1, x1, :lo12:g_h
    ldr  w3, [x1]
    mul  w2, w2, w3
    adrp x1, g_fsz
    add  x1, x1, :lo12:g_fsz
    str  w2, [x1]

    adrp x0, g_w
    ldr  w0, [x0, :lo12:g_w]
    cbz  w0, err_fmt
    adrp x0, g_h
    ldr  w0, [x0, :lo12:g_h]
    cbz  w0, err_fmt
    adrp x0, g_count
    ldr  w0, [x0, :lo12:g_count]
    cbz  w0, err_fmt

    adrp x0, g_fsz
    ldr  w0, [x0, :lo12:g_fsz]
    adrp x1, g_count
    ldr  w1, [x1, :lo12:g_count]
    mul  x1, x0, x1
    add  x1, x1, #14
    adrp x2, g_expect
    str  x1, [x2, :lo12:g_expect]
    adrp x2, g_size
    ldr  x2, [x2, :lo12:g_size]
    cmp  x1, x2
    b.ne err_size

    bl   build_lut
    bl   setup_viewport


    // 收敛 start/end
    adrp x0, g_start
    add  x0, x0, :lo12:g_start
    ldr  w1, [x0]
    adrp x2, g_count
    add  x2, x2, :lo12:g_count
    ldr  w3, [x2]
    cmp  w1, w3
    b.lo 1f
    b    err_start
1:  str  w1, [x0]
    adrp x2, g_cur
    add  x2, x2, :lo12:g_cur
    str  w1, [x2]
    adrp x2, g_limit
    add  x2, x2, :lo12:g_limit
    ldr  w4, [x2]
    add  w4, w4, w1
    cmp  w4, w3
    b.lo 2f
    mov  w4, w3
2:  adrp x2, g_end
    add  x2, x2, :lo12:g_end
    str  w4, [x2]

    bl   audio_start_process
    // 最多等 300ms 让音频流就绪；卡住也不会拖死画面
    mov  w24, #30
31: adrp x0, g_audio_ready
    add  x0, x0, :lo12:g_audio_ready
    ldr  w0, [x0]
    cbnz w0, 32f
    adrp x1, req
    add  x1, x1, :lo12:req
    str  xzr, [x1]
    mov  w0, #10
    lsl  x0, x0, #20
    str  x0, [x1, #8]
    mov  x0, #0
    mov  x8, #SYS_nanosleep
    svc  #0
    subs w24, w24, #1
    b.ne 31b
32:
    bl   install_signals

    // 隐藏光标再清屏，播放期间不出现白色光标块
    adrp x0, g_plain
    add  x0, x0, :lo12:g_plain
    ldr  w0, [x0]
    cbnz w0, 30f
    mov  x0, #1
    adrp x1, s_hide
    add  x1, x1, :lo12:s_hide
    mov  x2, #s_hide_len
    mov  x8, #SYS_write
    svc  #0
30:
    // 清屏
    adrp x0, g_plain
    add  x0, x0, :lo12:g_plain
    ldr  w0, [x0]
    cbnz w0, 3f
    mov  x0, #1
    adrp x1, s_clear
    add  x1, x1, :lo12:s_clear
    mov  x2, #s_clear_len
    mov  x8, #SYS_write
    svc  #0
3:
    // 帧间隔
    adrp x0, g_fps
    add  x0, x0, :lo12:g_fps
    ldr  w3, [x0]
    cbz  w3, no_timer
    mov w0, #0xca00
    movk w0, #0x3b9a, lsl #16
    udiv x0, x0, x3
    adrp x1, g_interval
    add  x1, x1, :lo12:g_interval
    str  x0, [x1]
    mov  x0, #CLOCK_MONOTONIC
    adrp x1, ts
    add  x1, x1, :lo12:ts
    mov  x8, #SYS_clock_gettime
    svc  #0
    adrp x1, ts
    add  x1, x1, :lo12:ts
    ldr  x2, [x1]
    mov w3, #0xca00
    movk w3, #0x3b9a, lsl #16
    mul  x2, x2, x3
    ldr  x3, [x1, #8]
    add  x2, x2, x3
    adrp x1, g_t0
    add  x1, x1, :lo12:g_t0
    str  x2, [x1]
no_timer:

play_loop:
    bl   check_resize
    adrp x0, g_cur
    add  x0, x0, :lo12:g_cur
    ldr  w1, [x0]
    adrp x2, g_end
    add  x2, x2, :lo12:g_end
    ldr  w3, [x2]
    cmp  w1, w3
    b.hs done

    // 帧指针
    adrp x0, g_fsz
    add  x0, x0, :lo12:g_fsz
    ldr  w2, [x0]
    mul  x2, x2, x1
    adrp x3, g_base
    add  x3, x3, :lo12:g_base
    ldr  x3, [x3]
    add  x3, x3, x2
    add  x3, x3, #14
    mov  x19, x3                 // 源帧

    bl   render_frame
    bl   render_hud

    // 输出
    mov  x0, #1
    adrp x1, outbuf
    add  x1, x1, :lo12:outbuf
    mov  x2, x20                 // 缓冲区末尾
    sub  x2, x2, x1
    mov  x8, #SYS_write
    svc  #0

    // 定时
    adrp x0, g_fps
    add  x0, x0, :lo12:g_fps
    ldr  w0, [x0]
    cbz  w0, advance
    mov  x0, #CLOCK_MONOTONIC
    adrp x1, ts
    add  x1, x1, :lo12:ts
    mov  x8, #SYS_clock_gettime
    svc  #0
    adrp x1, ts
    add  x1, x1, :lo12:ts
    ldr  x2, [x1]
    mov w3, #0xca00
    movk w3, #0x3b9a, lsl #16
    mul  x2, x2, x3
    ldr  x3, [x1, #8]
    add  x2, x2, x3              // now
    adrp x1, g_cur
    add  x1, x1, :lo12:g_cur
    ldr  w3, [x1]
    adrp x1, g_start
    add  x1, x1, :lo12:g_start
    ldr  w4, [x1]
    sub  w3, w3, w4
    add  w3, w3, #1
    adrp x1, g_interval
    add  x1, x1, :lo12:g_interval
    ldr  x4, [x1]
    mul  x3, x4, x3
    adrp x1, g_t0
    add  x1, x1, :lo12:g_t0
    ldr  x4, [x1]
    add  x3, x3, x4              // target
    subs x3, x3, x2              // delta
    b.le advance
    mov w4, #0xca00
    movk w4, #0x3b9a, lsl #16
    udiv x5, x3, x4
    msub x6, x5, x4, x3
    adrp x1, req
    add  x1, x1, :lo12:req
    str  x5, [x1]
    str  x6, [x1, #8]
    adrp x2, req
    add  x2, x2, :lo12:req
    mov  x0, #1                  // CLOCK_MONOTONIC
    mov  x1, #0                  // 相对时间
    mov  x3, #0                  // 不取剩余时间
    mov  x8, #SYS_nanosleep
    svc  #0
advance:
    adrp x0, g_cur
    add  x0, x0, :lo12:g_cur
    ldr  w1, [x0]
    add  w1, w1, #1
    str  w1, [x0]
    b    play_loop

done:
    adrp x0, g_plain
    add  x0, x0, :lo12:g_plain
    ldr  w0, [x0]
    cbnz w0, 4f
    mov  x0, #1
    adrp x1, s_restore
    add  x1, x1, :lo12:s_restore
    mov  x2, #s_restore_len
    mov  x8, #SYS_write
    svc  #0
4:  mov  x0, #0
    mov  x8, #SYS_exit
    svc  #0

// ---------------------------------------------------------------- 渲染
// x19 = 帧数据；输出写到 outbuf，末尾放 x20
// 先把整帧降采样成 80x30 的亮度格，梯度在格子上算
build_lum:
    stp  x29, x30, [sp, #-16]!
    adrp x0, g_smooth
    add  x0, x0, :lo12:g_smooth
    ldr  w27, [x0]
    mov  w22, #0
bl_row:
    adrp x0, g_oh
    add  x0, x0, :lo12:g_oh
    ldr  w0, [x0]
    cmp  w22, w0
    b.hs bl_done

    adrp x0, g_rowmap
    add  x0, x0, :lo12:g_rowmap
    ldrb w26, [x0, w22, uxtw]
    mov  w1, #80
    mul  w1, w26, w1
    adrp x0, g_cur
    add  x0, x0, :lo12:g_cur
    ldr  w2, [x0]
    adrp x0, g_fsz
    add  x0, x0, :lo12:g_fsz
    ldr  w3, [x0]
    mul  w2, w2, w3
    add  w1, w1, w2
    adrp x0, g_base
    add  x0, x0, :lo12:g_base
    ldr  x0, [x0]
    add  x0, x0, #14
    add  x19, x0, x1

    add  x25, x19, #80
    cmp  w26, #29
    b.lo 1f
    mov  x25, x19
1:
    mov  w23, #0
bl_col:
    adrp x0, g_ow
    add  x0, x0, :lo12:g_ow
    ldr  w0, [x0]
    cmp  w23, w0
    b.hs bl_next

    adrp x0, g_colmap
    add  x0, x0, :lo12:g_colmap
    ldrb w1, [x0, w23, uxtw]
    cbz  w27, 2f
    add  w2, w1, #1
    cmp  w2, #79
    b.ls 3f
    mov  w2, #79
3:  ldrb w3, [x19, w1, uxtw]
    ldrb w4, [x19, w2, uxtw]
    ldrb w5, [x25, w1, uxtw]
    ldrb w6, [x25, w2, uxtw]
    add  w3, w3, w4
    add  w5, w5, w6
    add  w3, w3, w5
    lsr  w24, w3, #2
    b    4f
2:  ldrb w24, [x19, w1, uxtw]
4:
    mov  w0, #80
    mul  w0, w22, w0
    add  w0, w0, w23
    adrp x1, g_lum
    add  x1, x1, :lo12:g_lum
    strb w24, [x1, w0, uxtw]
    add  w23, w23, #1
    b    bl_col

bl_next:
    add  w22, w22, #1
    b    bl_row
bl_done:
    ldp  x29, x30, [sp], #16
    ret

render_frame:
    stp  x29, x30, [sp, #-16]!
    adrp x20, outbuf
    add  x20, x20, :lo12:outbuf
    bl   build_lum

    // 窄终端做 2x2 平均，宽终端逐像素采样
    adrp x0, g_smooth
    add  x0, x0, :lo12:g_smooth
    ldr  w27, [x0]

    adrp x0, g_plain
    add  x0, x0, :lo12:g_plain
    ldr  w0, [x0]
    cbnz w0, rf_plain_start

    // 暖色按亮度分 7 档，只有变色时才发一次转义
    mov  w21, #-1                // 上次颜色档
    mov  w22, #0
    b    rf_row_loop

rf_plain_start:
    mov  w22, #0

rf_row_loop:
    adrp x0, g_oh
    add  x0, x0, :lo12:g_oh
    ldr  w0, [x0]
    cmp  w22, w0
    b.hs rf_rows_done

    // 源行 = base + 14 + rowmap[y] * 80
    adrp x0, g_rowmap
    add  x0, x0, :lo12:g_rowmap
    ldrb w26, [x0, w22, uxtw]
    mov  w1, #80
    mul  w1, w26, w1
    adrp x0, g_cur
    add  x0, x0, :lo12:g_cur
    ldr  w2, [x0]
    adrp x0, g_fsz
    add  x0, x0, :lo12:g_fsz
    ldr  w3, [x0]
    mul  w2, w2, w3
    add  w1, w1, w2
    adrp x0, g_base
    add  x0, x0, :lo12:g_base
    ldr  x0, [x0]
    add  x0, x0, #14
    add  x19, x0, x1

    // 下一源行（最后一行时复用本行）
    add  x25, x19, #80
    cmp  w26, #29
    b.lo 1f
    mov  x25, x19
1:
    mov  w0, #80
    mul  w0, w22, w0
    adrp x26, g_lum
    add  x26, x26, :lo12:g_lum
    add  x26, x26, w0, uxtw
    adrp x0, g_plain
    add  x0, x0, :lo12:g_plain
    ldr  w0, [x0]
    cbnz w0, rf_plain_row

    mov  w0, #27
    strb w0, [x20]
    mov  w0, #'['
    strb w0, [x20, #1]
    add  x20, x20, #2
    adrp x0, g_top
    add  x0, x0, :lo12:g_top
    ldr  w0, [x0]
    add  w0, w0, w22
    add  w0, w0, #1
    bl   emit_u32
    mov  w0, #';'
    strb w0, [x20]
    mov  w0, #'1'
    strb w0, [x20, #1]
    mov  w0, #'H'
    strb w0, [x20, #2]
    add  x20, x20, #3

rf_plain_row:
    mov  w23, #0

rf_col_loop:
    adrp x0, g_ow
    add  x0, x0, :lo12:g_ow
    ldr  w0, [x0]
    cmp  w23, w0
    b.hs rf_col_done

    mov  w28, w23
    ldrb w28, [x26, w28, uxtw]   // 格子亮度

rf_emit_glyph:
    // 左邻
    cbz  w23, 40f
    sub  w0, w23, #1
    ldrb w4, [x26, w0, uxtw]
    b    41f
40: mov  w4, w28
41:
    // 右邻
    add  w0, w23, #1
    adrp x1, g_ow
    add  x1, x1, :lo12:g_ow
    ldr  w1, [x1]
    cmp  w0, w1
    b.hs 42f
    ldrb w6, [x26, w0, uxtw]
    b    43f
42: mov  w6, w28
43:
    // 上邻
    cbz  w22, 44f
    sub  x1, x26, #80
    ldrb w7, [x1, w23, uxtw]
    b    45f
44: mov  w7, w28
45:
    // 下邻
    add  w0, w22, #1
    adrp x1, g_oh
    add  x1, x1, :lo12:g_oh
    ldr  w1, [x1]
    cmp  w0, w1
    b.hs 46f
    add  x1, x26, #80
    ldrb w9, [x1, w23, uxtw]
    b    47f
46: mov  w9, w28
47:
    // 梯度 = 四邻最大差
    sub  w0, w28, w4
    cmp  w0, #0
    cneg w0, w0, mi
    sub  w1, w28, w6
    cmp  w1, #0
    cneg w1, w1, mi
    cmp  w0, w1
    csel w0, w0, w1, hs
    sub  w1, w28, w7
    cmp  w1, #0
    cneg w1, w1, mi
    cmp  w0, w1
    csel w0, w0, w1, hs
    sub  w1, w28, w9
    cmp  w1, #0
    cneg w1, w1, mi
    cmp  w0, w1
    csel w24, w0, w1, hs        // 梯度

    // 强边缘用星点，内部用细纹抖动
    cmp  w24, #45
    b.lo 50f
    cmp  w28, #110
    b.lo 50f
    cmp  w28, #180
    b.lo 48f
    mov  w24, #'*'
    b    60f
48: mov  w24, #'+'
    b    60f
50:
    mov  w1, w23
    mov  w2, #7
    mul  w1, w1, w2
    mov  w2, w22
    mov  w3, #13
    madd w1, w2, w3, w1
    and  w1, w1, #3
    cmp  w28, #195
    b.lo 51f
    adrp x0, gh1
    add  x0, x0, :lo12:gh1
    ldrb w24, [x0, w1, uxtw]
    b    60f
51: cmp  w28, #155
    b.lo 52f
    adrp x0, gh2
    add  x0, x0, :lo12:gh2
    ldrb w24, [x0, w1, uxtw]
    b    60f
52: cmp  w28, #115
    b.lo 53f
    adrp x0, gh3
    add  x0, x0, :lo12:gh3
    ldrb w24, [x0, w1, uxtw]
    b    60f
53: cmp  w28, #75
    b.lo 54f
    adrp x0, gh4
    add  x0, x0, :lo12:gh4
    ldrb w24, [x0, w1, uxtw]
    b    60f
54: cmp  w28, #35
    b.lo 55f
    adrp x0, gh5
    add  x0, x0, :lo12:gh5
    ldrb w24, [x0, w1, uxtw]
    b    60f
55: cmp  w28, #8
    b.lo 56f
    mov  w24, #'.'
    b    60f
56: mov  w24, #' '
60:
    adrp x0, g_plain
    add  x0, x0, :lo12:g_plain
    ldr  w0, [x0]
    cbnz w0, rf_write_glyph

    // 亮度分 7 档暖色，换档才发一次颜色
    mov  w1, #7
    mul  w1, w28, w1
    lsr  w1, w1, #8
    cmp  w1, w21
    b.eq rf_write_glyph
    mov  w21, w1
    adrp x0, esc_col
    add  x0, x0, :lo12:esc_col
    ldr  x2, [x0]
    str  x2, [x20]
    add  x20, x20, #7
    adrp x2, color_lut
    add  x2, x2, :lo12:color_lut
    add  w3, w1, w1, lsl #1
    add  x2, x2, w3, uxtw
    ldrb w0, [x2]
    bl   emit_u32
    mov  w0, #';'
    strb w0, [x20]
    add  x20, x20, #1
    ldrb w0, [x2, #1]
    bl   emit_u32
    mov  w0, #';'
    strb w0, [x20]
    add  x20, x20, #1
    ldrb w0, [x2, #2]
    bl   emit_u32
    mov  w0, #'m'
    strb w0, [x20]
    add  x20, x20, #1

rf_write_glyph:
    mov  w0, w24
    strb w0, [x20]
    add  x20, x20, #1
    add  w23, w23, #1
    b    rf_col_loop

rf_col_done:
    adrp x0, g_plain
    add  x0, x0, :lo12:g_plain
    ldr  w0, [x0]
    cbz  w0, 1f
    mov  w0, #10
    strb w0, [x20]
    add  x20, x20, #1
    b    rf_next_row
1:
    // 擦掉本行右侧的旧字符，避免上一帧残留
    mov  w0, #27
    strb w0, [x20]
    mov  w0, #'['
    strb w0, [x20, #1]
    mov  w0, #'K'
    strb w0, [x20, #2]
    add  x20, x20, #3

rf_next_row:
    add  w22, w22, #1
    b    rf_row_loop

rf_rows_done:
    adrp x0, g_plain
    add  x0, x0, :lo12:g_plain
    ldr  w0, [x0]
    cbnz w0, rf_ret
    mov  w0, #27
    strb w0, [x20]
    mov  w0, #'['
    strb w0, [x20, #1]
    mov  w0, #'9'
    strb w0, [x20, #2]
    mov  w0, #'9'
    strb w0, [x20, #3]
    mov  w0, #'9'
    strb w0, [x20, #4]
    mov  w0, #';'
    strb w0, [x20, #5]
    mov  w0, #'1'
    strb w0, [x20, #6]
    mov  w0, #'H'
    strb w0, [x20, #7]
    add  x20, x20, #8

rf_ret:
    ldp  x29, x30, [sp], #16
    ret

// 画面下方一条细进度线：━ 已播 / ─ 未播
render_hud:
    stp  x29, x30, [sp, #-16]!
    adrp x0, g_plain
    add  x0, x0, :lo12:g_plain
    ldr  w0, [x0]
    cbnz w0, rh_ret

    adrp x0, winsize
    add  x0, x0, :lo12:winsize
    ldrh w1, [x0]                // 终端行数
    cbz  w1, rh_ret

    adrp x0, g_top
    add  x0, x0, :lo12:g_top
    ldr  w2, [x0]
    adrp x0, g_oh
    add  x0, x0, :lo12:g_oh
    ldr  w3, [x0]
    add  w2, w2, w3
    add  w2, w2, #1              // 画面下一行
    cmp  w2, w1
    b.hi rh_ret
    cbz  w2, rh_ret

    mov  w0, #27
    strb w0, [x20]
    mov  w0, #'['
    strb w0, [x20, #1]
    add  x20, x20, #2
    mov  w0, w2
    bl   emit_u32
    mov  w0, #';'
    strb w0, [x20]
    mov  w0, #'1'
    strb w0, [x20, #1]
    mov  w0, #'H'
    strb w0, [x20, #2]
    add  x20, x20, #3

    adrp x0, g_ow
    add  x0, x0, :lo12:g_ow
    ldr  w4, [x0]
    sub  w4, w4, #1              // 留一列，防止行尾折行
    cbz  w4, rh_ret
    adrp x0, g_cur
    add  x0, x0, :lo12:g_cur
    ldr  w5, [x0]
    adrp x0, g_count
    add  x0, x0, :lo12:g_count
    ldr  w6, [x0]
    cbz  w6, rh_ret
    mov  w7, w5
    mul  w7, w7, w4
    udiv w7, w7, w6
    cmp  w7, w4
    b.ls 1f
    mov  w7, w4
1:
    adrp x0, hud_fill_col
    add  x0, x0, :lo12:hud_fill_col
    bl   copy19
    mov  w8, #0
2:  cmp  w8, w7
    b.hs 3f
    adrp x9, hud_on
    add  x9, x9, :lo12:hud_on
    ldr  w10, [x9]
    str  w10, [x20]
    add  x20, x20, #3
    add  w8, w8, #1
    b    2b
3:
    adrp x0, hud_empty_col
    add  x0, x0, :lo12:hud_empty_col
    bl   copy19
    mov  w8, w7
4:  cmp  w8, w4
    b.hs 5f
    adrp x9, hud_off
    add  x9, x9, :lo12:hud_off
    ldr  w10, [x9]
    str  w10, [x20]
    add  x20, x20, #3
    add  w8, w8, #1
    b    4b
5:
    mov  w0, #27
    strb w0, [x20]
    mov  w0, #'['
    strb w0, [x20, #1]
    mov  w0, #'9'
    strb w0, [x20, #2]
    mov  w0, #'9'
    strb w0, [x20, #3]
    mov  w0, #'9'
    strb w0, [x20, #4]
    mov  w0, #';'
    strb w0, [x20, #5]
    mov  w0, #'1'
    strb w0, [x20, #6]
    mov  w0, #'H'
    strb w0, [x20, #7]
    add  x20, x20, #8
rh_ret:
    ldp  x29, x30, [sp], #16
    ret

// 复制 19 字节颜色转义，x20 前进
copy19:
    ldr  x1, [x0]
    str  x1, [x20]
    ldr  x1, [x0, #8]
    str  x1, [x20, #8]
    ldrb w1, [x0, #16]
    strb w1, [x20, #16]
    ldrb w1, [x0, #17]
    strb w1, [x20, #17]
    ldrb w1, [x0, #18]
    strb w1, [x20, #18]
    add  x20, x20, #19
    ret

// ---------------------------------------------------------------- 视口
// 默认 80x30，再按真实终端尺寸重排
setup_viewport:
    stp  x29, x30, [sp, #-16]!
    adrp x0, g_ow
    add  x0, x0, :lo12:g_ow
    mov  w1, #80
    str  w1, [x0]
    adrp x0, g_oh
    add  x0, x0, :lo12:g_oh
    mov  w1, #30
    str  w1, [x0]
    adrp x0, g_top
    add  x0, x0, :lo12:g_top
    str  wzr, [x0]
    adrp x0, g_last_rows
    add  x0, x0, :lo12:g_last_rows
    str  wzr, [x0]
    adrp x0, g_last_cols
    add  x0, x0, :lo12:g_last_cols
    str  wzr, [x0]
    bl   sv_maps_default
    bl   check_resize
    ldp  x29, x30, [sp], #16
    ret

// 每帧查一次终端尺寸；变了就重排网格并清屏
// 键盘弹起、收起时行数会变，不重排就会越界滚屏、画面错位
check_resize:
    stp  x29, x30, [sp, #-16]!
    adrp x0, g_plain
    add  x0, x0, :lo12:g_plain
    ldr  w0, [x0]
    cbnz w0, cr_ret

    mov  x0, #0
    mov  x1, #0x5413
    adrp x2, winsize
    add  x2, x2, :lo12:winsize
    mov  x8, #SYS_ioctl
    svc  #0
    cbnz x0, cr_ret

    adrp x0, winsize
    add  x0, x0, :lo12:winsize
    ldrh w1, [x0]                // 行
    ldrh w2, [x0, #2]            // 列
    cbz  w1, cr_ret
    cbz  w2, cr_ret
    adrp x0, g_last_rows
    add  x0, x0, :lo12:g_last_rows
    ldr  w3, [x0]
    adrp x0, g_last_cols
    add  x0, x0, :lo12:g_last_cols
    ldr  w4, [x0]
    cmp  w1, w3
    b.ne cr_new
    cmp  w2, w4
    b.eq cr_ret
cr_new:
    adrp x0, g_last_rows
    add  x0, x0, :lo12:g_last_rows
    str  w1, [x0]
    adrp x0, g_last_cols
    add  x0, x0, :lo12:g_last_cols
    str  w2, [x0]
    bl   layout
    mov  x0, #1
    adrp x1, s_clear
    add  x1, x1, :lo12:s_clear
    mov  x2, #s_clear_len
    mov  x8, #SYS_write
    svc  #0
cr_ret:
    ldp  x29, x30, [sp], #16
    ret

// w1 = 行数，w2 = 列数
// 宽取满列，高按 80x30 的视觉比例算；屏幕够高就填满，纵向最多拉 1.6 倍
layout:
    stp  x29, x30, [sp, #-16]!
    sub  w9, w2, #1
    cmp  w9, #79
    b.ls 1f
    mov  w9, #79
1:  cmp  w9, #2
    b.ge 2f
    mov  w9, #2
2:  sub  w10, w1, #2             // 留一行放进度线
    cmp  w10, #96
    b.ls 3f
    mov  w10, #96
3:  cmp  w10, #6
    b.ge 4f
    mov  w10, w1
    cmp  w10, #1
    b.ge 4f
    mov  w10, #1
4:  add  w11, w9, w9, lsl #1     // 3*宽
    lsr  w11, w11, #3            // 自然高
    cbnz w11, 5f
    mov  w11, #1
5:  lsl  w12, w11, #3            // 1.6 倍上限
    mov  w13, #5
    udiv w12, w12, w13
    mov  w14, w10
    cmp  w14, w12
    b.ls 6f
    mov  w14, w12
6:  cmp  w14, w11                // 不低于自然高
    b.hs 7f
    mov  w14, w11
    cmp  w14, w10
    b.ls 7f
    mov  w14, w10
7:  cmp  w2, #110                // 宽终端不硬拉，保持比例
    b.lo 8f
    mov  w14, w11
8:  cmp  w14, w10
    b.ls 9f
    mov  w14, w10
9:  adrp x0, g_ow
    add  x0, x0, :lo12:g_ow
    str  w9, [x0]
    adrp x0, g_oh
    add  x0, x0, :lo12:g_oh
    str  w14, [x0]
    adrp x0, g_top
    add  x0, x0, :lo12:g_top
    sub  w15, w1, #1
    sub  w15, w15, w14
    lsr  w15, w15, #1
    str  w15, [x0]
    bl   sv_maps_default
    ldp  x29, x30, [sp], #16
    ret

// 按 g_ow / g_oh 重建列映射与行映射（映射回 80x30 源格）
sv_maps_default:
    adrp x0, g_ow
    add  x0, x0, :lo12:g_ow
    ldr  w1, [x0]
    adrp x0, g_oh
    add  x0, x0, :lo12:g_oh
    ldr  w2, [x0]
    adrp x6, g_colmap
    add  x6, x6, :lo12:g_colmap
    mov  w7, #0
11: cmp  w7, w1
    b.hs 13f
    cmp  w1, #1
    b.eq 12f
    sub  w8, w1, #1
    mov  w9, #79
    mul  w9, w7, w9
    udiv w9, w9, w8
    b    14f
12: mov  w9, #0
14: strb w9, [x6, w7, uxtw]
    add  w7, w7, #1
    b    11b
13: adrp x6, g_rowmap
    add  x6, x6, :lo12:g_rowmap
    mov  w7, #0
15: cmp  w7, w2
    b.hs sv_done
    cmp  w2, #1
    b.eq 16f
    sub  w8, w2, #1
    mov  w9, #29
    mul  w9, w7, w9
    udiv w9, w9, w8
    b    17f
16: mov  w9, #0
17: strb w9, [x6, w7, uxtw]
    add  w7, w7, #1
    b    15b
sv_done:
    adrp x0, g_smooth
    add  x0, x0, :lo12:g_smooth
    mov  w3, #0
    adrp x1, g_ow
    add  x1, x1, :lo12:g_ow
    ldr  w1, [x1]
    cmp  w1, #80
    b.lo 18f
    adrp x1, g_oh
    add  x1, x1, :lo12:g_oh
    ldr  w1, [x1]
    cmp  w1, #30
    b.hs 19f
18: mov  w3, #1
19: str  w3, [x0]
    ret

// ---------------------------------------------------------------- 色表
build_lut:
    adrp x10, anc_x
    add  x10, x10, :lo12:anc_x
    adrp x11, anc_rgb
    add  x11, x11, :lo12:anc_rgb
    adrp x12, lut
    add  x12, x12, :lo12:lut
    mov  w0, #0                  // l
lut_l:
    cmp  w0, #256
    b.hs lut_done
    mov  w1, #1000
    mul  w1, w0, w1
    mov  w2, #255
    udiv w1, w1, w2              // t
    mov  w3, #0                  // a
lut_find:
    add  w4, w3, #1
    cmp  w4, #7
    b.hs lut_last
    ldrh w5, [x10, w4, uxtw #1]
    cmp  w5, w1
    b.hs lut_found
    add  w3, w3, #1
    b    lut_find
lut_last:
    mov  w3, #5
lut_found:
    ldrh w5, [x10, w3, uxtw #1]  // x0
    add  w4, w3, #1
    ldrh w6, [x10, w4, uxtw #1]  // x1
    sub  w6, w6, w5              // dx
    sub  w7, w1, w5              // t-x0
    mov  w8, #4096
    cbz  w6, lut_k
    mov  w9, #4096
    mul  w7, w7, w9
    udiv w8, w7, w6
lut_k:
    mov  w9, #0                  // 通道
lut_c:
    cmp  w9, #3
    b.hs lut_cdone
    add  w4, w3, w3, lsl #1
    add  w4, w4, w9
    ldrb w5, [x11, w4, uxtw]
    add  w4, w4, #3
    ldrb w6, [x11, w4, uxtw]
    sub  w6, w6, w5
    mul  w6, w6, w8
    asr  w6, w6, #12
    add  w5, w5, w6
    cmp  w5, #0
    b.ge 1f
    mov  w5, #0
1:  cmp  w5, #255
    b.le 2f
    mov  w5, #255
2:  add  w4, w0, w0, lsl #1
    add  w4, w4, w9
    strb w5, [x12, w4, uxtw]
    add  w9, w9, #1
    b    lut_c
lut_cdone:
    add  w0, w0, #1
    b    lut_l
lut_done:
    ret

// ---------------------------------------------------------------- 工具
// w0 = 数值，追加到 [x20]，x20 前进
emit_u32:
    adrp x9, scratch
    add  x9, x9, :lo12:scratch
    add  x9, x9, #8
    mov  w10, #10
1:  udiv w11, w0, w10
    msub w12, w11, w10, w0
    add  w12, w12, #'0'
    sub  x9, x9, #1
    strb w12, [x9]
    mov  w0, w11
    cbnz w0, 1b
    adrp x13, scratch
    add  x13, x13, :lo12:scratch
    add  x13, x13, #8
2:  cmp  x9, x13
    b.hs 3f
    ldrb w12, [x9]
    strb w12, [x20]
    add  x20, x20, #1
    add  x9, x9, #1
    b    2b
3:  ret

// x0、x1 是否相等的 C 字符串 -> w0
streq:
    mov  w5, #0
1:  ldrb w2, [x0]
    ldrb w3, [x1]
    cmp  w2, w3
    b.ne 2f
    cbz  w2, 3f
    add  x0, x0, #1
    add  x1, x1, #1
    b    1b
3:  mov  w5, #1
2:  mov  w0, w5
    ret

// x0 字符串 -> w0
atoi:
    mov  w5, #0
1:  ldrb w1, [x0]
    sub  w1, w1, #'0'
    cmp  w1, #9
    b.hi 2f
    mov  w2, #10
    mul  w5, w5, w2
    add  w5, w5, w1
    add  x0, x0, #1
    b    1b
2:  mov  w0, w5
    ret

// ---------------------------------------------------------------- 错误
err_open:
    mov  x0, #1
    adrp x1, s_err_open
    add  x1, x1, :lo12:s_err_open
    mov  x2, #s_err_open_len
    mov  x8, #SYS_write
    svc  #0
    b    exit1
err_fmt:
    mov  x0, #1
    adrp x1, s_err_fmt
    add  x1, x1, :lo12:s_err_fmt
    mov  x2, #s_err_fmt_len
    mov  x8, #SYS_write
    svc  #0
    b    exit1
err_size:
    adrp x1, s_err_size_pre
    add  x1, x1, :lo12:s_err_size_pre
    mov  x2, #s_err_size_pre_len
    bl   wr_str
    adrp x0, g_expect
    ldr  x0, [x0, :lo12:g_expect]
    bl   pr_u64
    adrp x1, s_err_size_mid
    add  x1, x1, :lo12:s_err_size_mid
    mov  x2, #s_err_size_mid_len
    bl   wr_str
    adrp x0, g_size
    ldr  x0, [x0, :lo12:g_size]
    bl   pr_u64
    adrp x1, s_err_nl
    add  x1, x1, :lo12:s_err_nl
    mov  x2, #s_err_nl_len
    bl   wr_str
    b    exit1
err_fps:
    adrp x1, s_err_fps
    add  x1, x1, :lo12:s_err_fps
    mov  x2, #s_err_fps_len
    bl   wr_str
    b    exit1
err_start:
    adrp x1, s_err_start_pre
    add  x1, x1, :lo12:s_err_start_pre
    mov  x2, #s_err_start_pre_len
    bl   wr_str
    adrp x0, g_start
    ldr  w0, [x0, :lo12:g_start]
    bl   pr_u64
    adrp x1, s_err_start_mid
    add  x1, x1, :lo12:s_err_start_mid
    mov  x2, #s_err_start_mid_len
    bl   wr_str
    adrp x0, g_count
    ldr  w0, [x0, :lo12:g_count]
    bl   pr_u64
    adrp x1, s_err_start_post
    add  x1, x1, :lo12:s_err_start_post
    mov  x2, #s_err_start_post_len
    bl   wr_str
    b    exit1

wr_str:
    mov  x0, #1
    mov  x8, #SYS_write
    svc  #0
    ret

pr_u64:
    stp  x29, x30, [sp, #-32]!
    mov  x29, sp
    adrp x9, scratch
    add  x9, x9, :lo12:scratch
    add  x9, x9, #40
    mov  x10, #10
1:  udiv x11, x0, x10
    msub x12, x11, x10, x0
    add  x12, x12, #'0'
    sub  x9, x9, #1
    strb w12, [x9]
    mov  x0, x11
    cbnz x0, 1b
    adrp x1, scratch
    add  x1, x1, :lo12:scratch
    add  x1, x1, #40
    sub  x2, x1, x9
    mov  x1, x9
    bl   wr_str
    ldp  x29, x30, [sp], #32
    ret
usage:
    mov  x0, #1
    adrp x1, s_usage
    add  x1, x1, :lo12:s_usage
    mov  x2, #s_usage_len
    mov  x8, #SYS_write
    svc  #0
exit1:
    mov  x0, #1
    mov  x8, #SYS_exit
    svc  #0

    .section .rodata
    .align 1
anc_x:
    .hword 0,180,380,580,750,880,1000
anc_rgb:
    .byte 59,10,10, 122,31,31, 181,70,46, 217,130,74
    .byte 232,176,106, 242,217,168, 251,243,226

// ---------------------------------------------------------------- 音频
    .text
    .balign 4
#ifdef WITH_AUDIO
audio_init:
    stp  x29, x30, [sp, #-16]!
    adrp x0, g_fps
    add  x0, x0, :lo12:g_fps
    ldr  w0, [x0]
    cbz  w0, ai_ret

    adrp x0, def_pcm
    add  x0, x0, :lo12:def_pcm
ai_open:
    mov  x1, x0
    mov  x0, #AT_FDCWD
    mov  x2, #O_RDONLY
    mov  x3, #0
    mov  x8, #SYS_openat
    svc  #0
    cmp  x0, #0
    b.lt ai_ret
    mov  x9, x0

    mov  x0, x9
    adrp x1, statbuf
    add  x1, x1, :lo12:statbuf
    mov  x8, #SYS_fstat
    svc  #0
    cmp  x0, #0
    b.lt ai_ret

    adrp x1, statbuf
    add  x1, x1, :lo12:statbuf
    ldr  x1, [x1, #48]
    mov  x0, #0
    mov  x2, #PROT_READ
    mov  x3, #MAP_PRIVATE
    mov  x4, x9
    mov  x5, #0
    mov  x8, #SYS_mmap
    svc  #0
    tbnz x0, #63, ai_ret

    adrp x1, g_pcm_base
    add  x1, x1, :lo12:g_pcm_base
    str  x0, [x1]
    adrp x1, statbuf
    add  x1, x1, :lo12:statbuf
    ldr  x1, [x1, #48]
    adrp x2, g_pcm_len
    add  x2, x2, :lo12:g_pcm_len
    str  x1, [x2]

    // 源字节/帧 = 24000/fps*2；输出帧/帧 = 48000/fps
    adrp x1, g_fps
    add  x1, x1, :lo12:g_fps
    ldr  w1, [x1]
    mov  w2, #24000
    udiv w2, w2, w1
    lsl  w2, w2, #1
    adrp x3, g_src_chunk
    add  x3, x3, :lo12:g_src_chunk
    str  w2, [x3]
    mov  w2, #48000
    udiv w2, w2, w1
    adrp x3, g_chunk
    add  x3, x3, :lo12:g_chunk
    str  w2, [x3]

    // 从 start 帧开始
    adrp x1, g_start
    add  x1, x1, :lo12:g_start
    ldr  w1, [x1]
    adrp x3, g_src_chunk
    add  x3, x3, :lo12:g_src_chunk
    ldr  w2, [x3]
    mul  w3, w1, w2
    adrp x4, g_pcm_base
    add  x4, x4, :lo12:g_pcm_base
    ldr  x5, [x4]
    add  x5, x5, x3
    str  x5, [x4]
    adrp x4, g_pcm_len
    add  x4, x4, :lo12:g_pcm_len
    ldr  x6, [x4]
    sub  x6, x6, x3
    str  x6, [x4]
    adrp x4, g_pcm_pos
    add  x4, x4, :lo12:g_pcm_pos
    str  xzr, [x4]

    adrp x0, g_builder
    add  x0, x0, :lo12:g_builder
    bl   AAudio_createStreamBuilder
    cbnz w0, ai_ret
    adrp x19, g_builder
    add  x19, x19, :lo12:g_builder
    ldr  x0, [x19]
    cbz  x0, ai_ret
    mov  w1, #0
    bl   AAudioStreamBuilder_setDirection
    ldr  x0, [x19]
    mov  w1, #1
    bl   AAudioStreamBuilder_setFormat
    ldr  x0, [x19]
    mov  w1, #2
    bl   AAudioStreamBuilder_setChannelCount
    ldr  x0, [x19]
    mov  w1, #48000
    bl   AAudioStreamBuilder_setSampleRate
    ldr  x0, [x19]
    mov  w1, #10
    bl   AAudioStreamBuilder_setPerformanceMode
    ldr  x0, [x19]
    adrp x1, g_stream
    add  x1, x1, :lo12:g_stream
    bl   AAudioStreamBuilder_openStream
    mov  w20, w0
    ldr  x0, [x19]
    bl   AAudioStreamBuilder_delete
    cbnz w20, ai_ret
    adrp x0, g_stream
    add  x0, x0, :lo12:g_stream
    ldr  x0, [x0]
    cbz  x0, ai_ret
    bl   AAudioStream_requestStart
    cbnz w0, ai_ret
    // 等音频服务把流真正拉起来，避免第一次 write 撞上 INVALID_STATE
    adrp x1, req
    add  x1, x1, :lo12:req
    str  xzr, [x1]
    mov  w0, #120
    lsl  x0, x0, #20
    str  x0, [x1, #8]
    mov  x0, #0
    mov  x8, #SYS_nanosleep
    svc  #0
    adrp x0, g_retry
    add  x0, x0, :lo12:g_retry
    str  wzr, [x0]
    adrp x0, g_audio
    add  x0, x0, :lo12:g_audio
    mov  w1, #1
    str  w1, [x0]
ai_ret:
    ldp  x29, x30, [sp], #16
    ret

audio_start_process:
    // 音频放到子进程：AAudio 任何阻塞都不会拖住画面
    mov  x0, #17                 // SIGCHLD
    mov  x1, #0
    mov  x2, #0
    mov  x3, #0
    mov  x4, #0
    mov  x8, #220                // clone
    svc  #0
    cbnz x0, asp_parent
    bl   audio_init
    adrp x0, g_audio_ready
    add  x0, x0, :lo12:g_audio_ready
    mov  w1, #1
    str  w1, [x0]
1:  bl   audio_pump
    adrp x0, g_audio
    add  x0, x0, :lo12:g_audio
    ldr  w0, [x0]
    cbz  w0, 2f
    adrp x0, g_pcm_pos
    add  x0, x0, :lo12:g_pcm_pos
    ldr  x0, [x0]
    adrp x1, g_pcm_len
    add  x1, x1, :lo12:g_pcm_len
    ldr  x1, [x1]
    cmp  x0, x1
    b.lo 1b
2:  mov  x0, #0
    mov  x8, #SYS_exit
    svc  #0
asp_parent:
    ret

audio_pump:
    stp  x29, x30, [sp, #-16]!
    adrp x0, g_audio
    add  x0, x0, :lo12:g_audio
    ldr  w0, [x0]
    cbz  w0, ap_ret
    adrp x0, g_stream
    add  x0, x0, :lo12:g_stream
    ldr  x0, [x0]
    cbz  x0, ap_ret

    // 源：24k 单声道；输出：48k 立体声，每个采样重复两次
    adrp x9, g_pcm_base
    add  x9, x9, :lo12:g_pcm_base
    ldr  x9, [x9]
    adrp x10, g_pcm_pos
    add  x10, x10, :lo12:g_pcm_pos
    ldr  x11, [x10]
    add  x9, x9, x11
    adrp x12, g_pcm_len
    add  x12, x12, :lo12:g_pcm_len
    ldr  x12, [x12]
    sub  x12, x12, x11           // 剩余源字节
    adrp x13, g_chunk
    add  x13, x13, :lo12:g_chunk
    ldr  w13, [x13]              // 输出帧数
    lsr  w14, w13, #1            // 源采样数
    lsl  w15, w14, #1
    cmp  x12, x15
    b.hs 1f
    lsr  w14, w12, #1
    cbz  w14, ap_ret
1:  adrp x10, audiobuf
    add  x10, x10, :lo12:audiobuf
    mov  w11, w14
2:  ldrh w12, [x9], #2
    strh w12, [x10], #2
    strh w12, [x10], #2
    strh w12, [x10], #2
    strh w12, [x10], #2
    subs w11, w11, #1
    b.ne 2b

    adrp x10, g_pcm_pos
    add  x10, x10, :lo12:g_pcm_pos
    ldr  x11, [x10]
    lsl  w12, w14, #1
    add  x11, x11, x12
    str  x11, [x10]

    adrp x1, audiobuf
    add  x1, x1, :lo12:audiobuf
    lsl  w2, w14, #1             // 输出帧数 = 源采样数*2
    cbz  w2, ap_ret
    adrp x0, g_stream
    add  x0, x0, :lo12:g_stream
    ldr  x0, [x0]
    mov  x3, #1000
    lsl  x3, x3, #20             // 1 秒超时，不能把 x3 留成随机值
    bl   AAudioStream_write
    cmp  x0, #0
    b.gt ap_ok
ap_fail:
    adrp x0, g_retry
    add  x0, x0, :lo12:g_retry
    ldr  w1, [x0]
    add  w1, w1, #1
    str  w1, [x0]
    cmp  w1, #40
    b.hs ap_disable
    // 30ms 后再试，给音频服务启动/缓冲留时间
    adrp x1, req
    add  x1, x1, :lo12:req
    str  xzr, [x1]
    mov  w0, #30
    lsl  x0, x0, #20
    str  x0, [x1, #8]
    mov  x0, #0
    mov  x8, #SYS_nanosleep
    svc  #0
    b    ap_out
ap_ok:
    adrp x0, g_retry
    add  x0, x0, :lo12:g_retry
    str  wzr, [x0]
    b    ap_out
ap_disable:
    adrp x0, g_audio
    add  x0, x0, :lo12:g_audio
    str  wzr, [x0]
ap_ret:
ap_out:
    ldp  x29, x30, [sp], #16
    ret
#else
audio_init:
    ret
audio_start_process:
    adrp x0, g_audio_ready
    add  x0, x0, :lo12:g_audio_ready
    mov  w1, #1
    str  w1, [x0]
    ret
audio_pump:
    ret
#endif


// Ctrl-C / kill 时恢复光标，避免终端一直“没有光标”
sig_handler:
    mov  x0, #1
    adrp x1, s_show
    add  x1, x1, :lo12:s_show
    mov  x2, #s_show_len
    mov  x8, #SYS_write
    svc  #0
    mov  x0, #0
    mov  x8, #SYS_exit
    svc  #0

install_signals:
    stp  x29, x30, [sp, #-16]!
    adrp x0, sig_handler
    add  x0, x0, :lo12:sig_handler
    adrp x1, sigact
    add  x1, x1, :lo12:sigact
    str  x0, [x1]
    str  xzr, [x1, #8]
    str  xzr, [x1, #16]
    str  xzr, [x1, #24]
    mov  x0, #2                  // SIGINT
    mov  x2, #0
    mov  x3, #8
    mov  x8, #134                // rt_sigaction
    svc  #0
    adrp x0, sig_handler
    add  x0, x0, :lo12:sig_handler
    adrp x1, sigact
    add  x1, x1, :lo12:sigact
    str  x0, [x1]
    str  xzr, [x1, #8]
    str  xzr, [x1, #16]
    str  xzr, [x1, #24]
    mov  x0, #15                 // SIGTERM
    mov  x2, #0
    mov  x3, #8
    mov  x8, #134
    svc  #0
    ldp  x29, x30, [sp], #16
    ret

show_menu:
    stp  x29, x30, [sp, #-16]!
    # 终端切原始模式，方向键即时到达
    mov  x0, #0
    mov  x1, #0x5401
    adrp x2, menu_term
    add  x2, x2, :lo12:menu_term
    mov  x8, #SYS_ioctl
    svc  #0
    adrp x0, menu_term
    add  x0, x0, :lo12:menu_term
    adrp x1, menu_raw
    add  x1, x1, :lo12:menu_raw
    mov  x2, #0
1:  ldr  x3, [x0, x2, lsl #3]
    str  x3, [x1, x2, lsl #3]
    add  x2, x2, #1
    cmp  x2, #8
    b.lo 1b
    adrp x1, menu_raw
    add  x1, x1, :lo12:menu_raw
    ldr  w3, [x1, #12]
    mov  w4, #10
    bic  w3, w3, w4
    str  w3, [x1, #12]
    mov  w4, #1
    strb w4, [x1, #23]
    strb wzr, [x1, #22]
    mov  x0, #0
    mov  x1, #0x5402
    adrp x2, menu_raw
    add  x2, x2, :lo12:menu_raw
    mov  x8, #SYS_ioctl
    svc  #0
    adrp x3, menu_sel
    add  x3, x3, :lo12:menu_sel
    str  wzr, [x3]

.Lmenu_redraw:
    adrp x1, s_clear
    add  x1, x1, :lo12:s_clear
    mov  x2, #s_clear_len
    bl   .Lmenu_wr
    adrp x1, s_title
    add  x1, x1, :lo12:s_title
    mov  x2, #s_title_len
    bl   .Lmenu_wr

    adrp x3, menu_sel
    add  x3, x3, :lo12:menu_sel
    ldr  w4, [x3]
    cmp  w4, #0
    b.ne 1f
    adrp x1, s_mark
    add  x1, x1, :lo12:s_mark
    b    2f
1:  adrp x1, s_blank
    add  x1, x1, :lo12:s_blank
2:  mov  x2, #2
    bl   .Lmenu_wr
    adrp x1, s_o1
    add  x1, x1, :lo12:s_o1
    mov  x2, #s_o1_len
    bl   .Lmenu_wr

    adrp x3, menu_sel
    add  x3, x3, :lo12:menu_sel
    ldr  w4, [x3]
    cmp  w4, #1
    b.ne 3f
    adrp x1, s_mark
    add  x1, x1, :lo12:s_mark
    b    4f
3:  adrp x1, s_blank
    add  x1, x1, :lo12:s_blank
4:  mov  x2, #2
    bl   .Lmenu_wr
    adrp x1, s_o2
    add  x1, x1, :lo12:s_o2
    mov  x2, #s_o2_len
    bl   .Lmenu_wr

    adrp x3, menu_sel
    add  x3, x3, :lo12:menu_sel
    ldr  w4, [x3]
    cmp  w4, #2
    b.ne 5f
    adrp x1, s_mark
    add  x1, x1, :lo12:s_mark
    b    6f
5:  adrp x1, s_blank
    add  x1, x1, :lo12:s_blank
6:  mov  x2, #2
    bl   .Lmenu_wr
    adrp x1, s_o3
    add  x1, x1, :lo12:s_o3
    mov  x2, #s_o3_len
    bl   .Lmenu_wr
    adrp x1, s_footer
    add  x1, x1, :lo12:s_footer
    mov  x2, #s_footer_len
    bl   .Lmenu_wr

.Lmenu_read:
    adrp x1, menu_key
    add  x1, x1, :lo12:menu_key
    bl   .Lmenu_getc
    cmp  x0, #1
    b.ne .Lmenu_quit
    adrp x1, menu_key
    add  x1, x1, :lo12:menu_key
    ldrb w3, [x1]
    cmp  w3, #27
    b.eq .Lmenu_esc
    cmp  w3, #13
    b.eq .Lmenu_enter
    cmp  w3, #10
    b.eq .Lmenu_enter
    cmp  w3, #'1'
    b.eq .Lmenu_30
    cmp  w3, #'2'
    b.eq .Lmenu_60
    cmp  w3, #'3'
    b.eq .Lmenu_quit
    cmp  w3, #'q'
    b.eq .Lmenu_quit
    b    .Lmenu_read

.Lmenu_esc:
    adrp x1, menu_key+1
    add  x1, x1, :lo12:menu_key+1
    bl   .Lmenu_getc
    cmp  x0, #1
    b.ne .Lmenu_quit
    adrp x1, menu_key
    add  x1, x1, :lo12:menu_key
    ldrb w3, [x1, #1]
    cmp  w3, #'['
    b.ne .Lmenu_read
    adrp x1, menu_key+2
    add  x1, x1, :lo12:menu_key+2
    bl   .Lmenu_getc
    cmp  x0, #1
    b.ne .Lmenu_quit
    adrp x1, menu_key
    add  x1, x1, :lo12:menu_key
    ldrb w3, [x1, #2]
    cmp  w3, #'A'
    b.eq .Lmenu_up
    cmp  w3, #'B'
    b.eq .Lmenu_down
    b    .Lmenu_read

.Lmenu_up:
    adrp x3, menu_sel
    add  x3, x3, :lo12:menu_sel
    ldr  w4, [x3]
    subs w4, w4, #1
    b.pl 1f
    mov  w4, #2
1:  str  w4, [x3]
    b    .Lmenu_redraw

.Lmenu_down:
    adrp x3, menu_sel
    add  x3, x3, :lo12:menu_sel
    ldr  w4, [x3]
    add  w4, w4, #1
    cmp  w4, #3
    b.lo 1f
    mov  w4, #0
1:  str  w4, [x3]
    b    .Lmenu_redraw

.Lmenu_enter:
    adrp x3, menu_sel
    add  x3, x3, :lo12:menu_sel
    ldr  w4, [x3]
    cbz  w4, .Lmenu_30
    cmp  w4, #1
    b.eq .Lmenu_60
    b    .Lmenu_quit

.Lmenu_30:
    adrp x3, g_fps
    add  x3, x3, :lo12:g_fps
    mov  w4, #30
    str  w4, [x3]
    b    .Lmenu_restore_ret
.Lmenu_60:
    adrp x3, g_fps
    add  x3, x3, :lo12:g_fps
    mov  w4, #60
    str  w4, [x3]
    b    .Lmenu_restore_ret

.Lmenu_quit:
    bl   .Lmenu_restore
    mov  x0, #0
    mov  x8, #SYS_exit
    svc  #0

.Lmenu_restore_ret:
    bl   .Lmenu_restore
    ldp  x29, x30, [sp], #16
    ret

.Lmenu_restore:
    mov  x0, #0
    mov  x1, #0x5402
    adrp x2, menu_term
    add  x2, x2, :lo12:menu_term
    mov  x8, #SYS_ioctl
    svc  #0
    ret

.Lmenu_wr:
    mov  x0, #1
    mov  x8, #SYS_write
    svc  #0
    ret

.Lmenu_getc:
    mov  x0, #0
    mov  x2, #1
    mov  x8, #63
    svc  #0
    ret

