// badapple.S —— 纯汇编 Bad Apple!! 终端播放器（aarch64 / Android / Termux）
//
// 直接走 Linux 系统调用，不链接 bionic、不用 libc，静态 PIE。
// 画面：读 data/frames.bin（BADP v2），按 80x30 单元格真彩色输出。
// 音频：这一版先不做（安卓的 AAudio/OpenSL 需要额外接口绑定），文档里注明。
//
// 汇编+链接（NDK）:
//   $NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android24-clang \
//       -nostdlib -static-pie -O2 -o badapple_asm badapple.S
// 运行:
//   ./badapple_asm [--fps N] [--start F] [--limit N] [--plain] [--file 路径]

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
s_restore:
    .byte 27,'[','0','m',10
s_restore_len = . - s_restore
s_err_open:
    .ascii "打不开帧数据文件\n"
s_err_open_len = . - s_err_open
s_err_fmt:
    .ascii "帧数据格式不对（需要 BADP v2）\n"
s_err_fmt_len = . - s_err_fmt
s_usage:
    .ascii "用法: ./badapple_asm [--fps N] [--start F] [--limit N] [--plain] [--file 路径]\n"
s_usage_len = . - s_usage

shade:
    .byte '#','*','.',' '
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
s_splash: .ascii "\x1b[2J\x1b[H\x1b[38;2;244;223;182m  BAD APPLE!!\x1b[0m  terminal player\n\n  6572 frames   80x30   3:39\n  ------------------------------------\n  starting\n"
s_splash_len = . - s_splash

s_menu: .ascii "\x1b[2J\x1b[HBad Apple!! terminal player\n\nEnter      = play 30 fps\n2 + Enter  = 60 fps\n3 + Enter  = quit\n\n> "
s_menu_len = . - s_menu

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
8:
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

    bl   build_lut


    // 收敛 start/end
    adrp x0, g_start
    add  x0, x0, :lo12:g_start
    ldr  w1, [x0]
    adrp x2, g_count
    add  x2, x2, :lo12:g_count
    ldr  w3, [x2]
    cmp  w1, w3
    b.lo 1f
    mov  w1, #0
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
render_frame:
    stp  x29, x30, [sp, #-16]!
    adrp x20, outbuf
    add  x20, x20, :lo12:outbuf
    mov  w21, #-1                // 上次颜色
    mov  w22, #0                 // y
row_loop:
    adrp x0, g_h
    add  x0, x0, :lo12:g_h
    ldr  w0, [x0]
    cmp  w22, w0
    b.hs row_done
    adrp x0, g_plain
    add  x0, x0, :lo12:g_plain
    ldr  w0, [x0]
    cbnz w0, row_plain

    mov  w0, #27
    strb w0, [x20]
    mov  w0, #'['
    strb w0, [x20, #1]
    add  x20, x20, #2
    add  w0, w22, #1
    bl   emit_u32
    mov  w0, #';'
    strb w0, [x20]
    mov  w0, #'1'
    strb w0, [x20, #1]
    mov  w0, #'H'
    strb w0, [x20, #2]
    add  x20, x20, #3

    mov  w23, #0                 // x
col_loop:
    adrp x0, g_w
    add  x0, x0, :lo12:g_w
    ldr  w0, [x0]
    cmp  w23, w0
    b.hs col_done
    ldrb w24, [x19], #1
    cmp  w24, w21
    b.eq same_color
    mov  w21, w24
    adrp x0, esc_col
    add  x0, x0, :lo12:esc_col
    ldr  x0, [x0]
    str  x0, [x20]
    add  x20, x20, #7
    adrp x0, lut
    add  x0, x0, :lo12:lut
    add  x0, x0, w24, uxtw
    add  x0, x0, w24, uxtw
    add  x0, x0, w24, uxtw
    ldrb w0, [x0]
    bl   emit_u32
    mov  w0, #';'
    strb w0, [x20]
    add  x20, x20, #1
    adrp x0, lut
    add  x0, x0, :lo12:lut
    add  x0, x0, w24, uxtw
    add  x0, x0, w24, uxtw
    add  x0, x0, w24, uxtw
    ldrb w0, [x0, #1]
    bl   emit_u32
    mov  w0, #';'
    strb w0, [x20]
    add  x20, x20, #1
    adrp x0, lut
    add  x0, x0, :lo12:lut
    add  x0, x0, w24, uxtw
    add  x0, x0, w24, uxtw
    add  x0, x0, w24, uxtw
    ldrb w0, [x0, #2]
    bl   emit_u32
    mov  w0, #'m'
    strb w0, [x20]
    add  x20, x20, #1
same_color:
    lsr  w0, w24, #6
    adrp x1, shade
    add  x1, x1, :lo12:shade
    ldrb w0, [x1, w0, uxtw]
    strb w0, [x20]
    add  x20, x20, #1
    add  w23, w23, #1
    b    col_loop
col_done:
    add  w22, w22, #1
    b    row_loop

row_plain:
    mov  w23, #0
col_p:
    adrp x0, g_w
    add  x0, x0, :lo12:g_w
    ldr  w0, [x0]
    cmp  w23, w0
    b.hs col_p_done
    ldrb w0, [x19], #1
    lsr  w0, w0, #6
    adrp x1, shade
    add  x1, x1, :lo12:shade
    ldrb w0, [x1, w0, uxtw]
    strb w0, [x20]
    add  x20, x20, #1
    add  w23, w23, #1
    b    col_p
col_p_done:
    mov  w0, #10
    strb w0, [x20]
    add  x20, x20, #1
    add  w22, w22, #1
    b    row_loop
row_done:
    ldp  x29, x30, [sp], #16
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

    // 每帧字节 = 24000/fps*2
    adrp x1, g_fps
    add  x1, x1, :lo12:g_fps
    ldr  w1, [x1]
    mov  w2, #24000
    udiv w2, w2, w1
    lsl  w2, w2, #1
    adrp x3, g_chunk
    add  x3, x3, :lo12:g_chunk
    str  w2, [x3]

    // 从 start 帧开始
    adrp x1, g_start
    add  x1, x1, :lo12:g_start
    ldr  w1, [x1]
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
    mov  w1, #1
    bl   AAudioStreamBuilder_setChannelCount
    ldr  x0, [x19]
    mov  w1, #24000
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
    adrp x0, g_audio
    add  x0, x0, :lo12:g_audio
    mov  w1, #1
    str  w1, [x0]
ai_ret:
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
    adrp x0, g_audio
    add  x0, x0, :lo12:g_audio
    ldr  w0, [x0]
    cbz  w0, ap_ret
    adrp x0, g_stream
    add  x0, x0, :lo12:g_stream
    ldr  x0, [x0]
    cbz  x0, ap_ret
    adrp x1, g_pcm_base
    add  x1, x1, :lo12:g_pcm_base
    ldr  x1, [x1]
    adrp x2, g_pcm_pos
    add  x2, x2, :lo12:g_pcm_pos
    ldr  x3, [x2]
    add  x1, x1, x3
    adrp x2, g_pcm_len
    add  x2, x2, :lo12:g_pcm_len
    ldr  x4, [x2]
    sub  x4, x4, x3
    cbz  x4, ap_ret
    adrp x2, g_chunk
    add  x2, x2, :lo12:g_chunk
    ldr  w2, [x2]
    cmp  x4, x2
    b.hs 1f
    and  x2, x4, #0xfffffffffffffffe
1:  lsr  x2, x2, #1
    cbz  x2, ap_ret
    movz w3, #0x2d00
    movk w3, #0x0131, lsl #16
    bl   AAudioStream_write
    cmp  x0, #0
    b.le ap_fail
    lsl  x0, x0, #1
    adrp x2, g_pcm_pos
    add  x2, x2, :lo12:g_pcm_pos
    ldr  x3, [x2]
    add  x3, x3, x0
    str  x3, [x2]
    ret
ap_fail:
    adrp x0, g_audio
    add  x0, x0, :lo12:g_audio
    str  wzr, [x0]
ap_ret:
    ret
#else
audio_init:
    ret
audio_start_process:
    ret
audio_pump:
    ret
#endif

show_menu:
    mov  x0, #1
    adrp x1, s_menu
    add  x1, x1, :lo12:s_menu
    mov  x2, #s_menu_len
    mov  x8, #SYS_write
    svc  #0
    mov  x0, #0
    adrp x1, menu_key
    add  x1, x1, :lo12:menu_key
    mov  x2, #16
    mov  x8, #63
    svc  #0
    cmp  x0, #1
    b.lt 1f
    adrp x1, menu_key
    add  x1, x1, :lo12:menu_key
    ldrb w3, [x1]
    cmp  w3, #'2'
    b.eq 2f
    cmp  w3, #'3'
    b.eq 9f
    cmp  w3, #'q'
    b.eq 9f
1:  adrp x4, g_fps
    add  x4, x4, :lo12:g_fps
    mov  w5, #30
    str  w5, [x4]
    ret
2:  adrp x4, g_fps
    add  x4, x4, :lo12:g_fps
    mov  w5, #60
    str  w5, [x4]
    ret
9:  mov  x0, #0
    mov  x8, #SYS_exit
    svc  #0
