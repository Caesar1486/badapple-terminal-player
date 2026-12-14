.set WITH_AUDIO, 0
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

    .section .text
.L0:
    .asciz "data/frames.bin"
.L1:
    .byte 27,'[','2','J',27,'[','H'
s_clear_len = . - .L1
.L2:
    .byte 27,'[','?','2','5','l'
s_hide_len = . - .L2
.L3:
    .byte 27,'[','?','2','5','h'
s_show_len = . - .L3
.L4:
    .byte 27,'[','?','2','5','h',27,'[','0','m',10
s_restore_len = . - .L4
.L5:
    .ascii "打不开帧数据文件\n"
s_err_open_len = . - .L5
.L6:
    .ascii "帧数据格式不对（需要 BADP v2）\n"
s_err_fmt_len = . - .L6
.L7:  .ascii "帧文件长度不符：期望 "
s_err_size_pre_len = . - .L7
.L8:  .ascii "，实际 "
s_err_size_mid_len = . - .L8
.L9:  .ascii "\n"
s_err_nl_len = . - .L9
.L10: .ascii "fps 只能是 30、60 或 0\n"
s_err_fps_len = . - .L10
.L11: .ascii "起始帧超出总帧数："
s_err_start_pre_len = . - .L11
.L12: .ascii "，共 "
s_err_start_mid_len = . - .L12
.L13: .ascii " 帧\n"
s_err_start_post_len = . - .L13
.L14:
    .ascii "用法: ./badapple_asm [--fps N] [--start F] [--limit N] [--plain] [--file 路径]\n"
s_usage_len = . - .L14
.L15:
    .ascii "参数值必须是非负十进制整数\n"
s_err_num_len = . - .L15

.L16:
    .byte 27,'[','3','8',';','2',';',0

.L17:  .asciz "--file"
.L18:   .asciz "--fps"
.L19: .asciz "--start"
.L20: .asciz "--limit"
.L21: .asciz "--plain"
.L22:  .asciz "--help"
.L23:   .asciz "assets/audio.pcm"

    .section .text
.L25:
    .ascii "xXnx"
.L26:
    .ascii "nt+n"
.L27:
    .ascii "+t:+"
.L28:
    .ascii ":.-:"
.L29:
    .ascii ".`'."
.L30:
    .byte 59,10,10, 122,31,31, 181,70,46, 217,130,74, 232,176,106, 242,217,168, 251,243,226
.L31:
    .ascii "\033[38;2;232;176;106m"
.L32:
    .ascii "\033[38;2;74;42;30m"
.L33:
    .byte 0xE2,0x94,0x81
.L34:
    .byte 0xE2,0x94,0x80
.L35: .ascii "\x1b[2J\x1b[H\x1b[38;2;244;223;182m  BAD APPLE!!\x1b[0m\n\n  3:39   6572 帧   80×30\n  ----------------------\n  正在播放  ...\n"
s_splash_len = . - .L35

.L36: .ascii "\x1b[38;2;251;243;226mBAD APPLE!!\x1b[0m\n3:39   6572 帧   80×30\n\x1b[38;2;181;70;46m----------------------\x1b[0m\n\n"
s_title_len = . - .L36
.L37:  .ascii "> "
.L38: .ascii "  "
.L39: .ascii "1  30 fps\n"
s_o1_len = . - .L39
.L40: .ascii "2  60 fps\n"
s_o2_len = . - .L40
.L41: .ascii "3  退出\n"
s_o3_len = . - .L41
.L42: .ascii "\n↑ ↓ 选择    Enter 开始\n"
s_footer_len = . - .L42

.section .bss
    .align 6
.L43:   .skip 262144
.L44:      .skip 768
.L45:  .skip 64
.L46:  .skip 160
.L47:       .skip 16
.L48:      .skip 16
.L49:   .skip 8
.L50:    .skip 4
.L51: .skip 4
.L52:  .skip 4
.L53:  .skip 4
.L54:    .skip 4
.L55:    .skip 4
.L56:  .skip 4
.L57:      .skip 4
.L58:      .skip 4
.L59:  .skip 4
.L60:    .skip 4
.L61:   .skip 8
.balign 8
.L62:   .skip 8
.L63: .skip 8
.L64: .skip 8
.L65:     .skip 8
.L66: .skip 8
.L67:  .skip 8
.L68:  .skip 8
.L69:    .skip 4
.L70:    .skip 4
.L71:   .skip 8
.L72:  .skip 8
.L73:   .skip 8
.L74:       .skip 4
.L75:       .skip 4
.L76:      .skip 4
.L77:   .skip 4
.L78:    .skip 8
.L79: .skip 4
.L80: .skip 4
.L81:      .skip 8192
.L82:   .skip 80
.L83: .skip 4
.align 6
.L84:   .skip 8192
.L85:   .skip 96
.L86:    .skip 4
.L87: .skip 4
.L88:     .skip 32
.L89:   .skip 4
.L90:  .skip 64
.L91:   .skip 64
.L213:  .skip 4

    .text
    .global _start
    .balign 16
_start:
    ldr x0, [sp]
    add x1, sp, 8

    sub  sp, sp, #48
    adrp x0, .L210
    add  x0, x0, :lo12:.L210
    str  x0, [sp]
    str  xzr, [sp, #8]
    str  xzr, [sp, #16]
    str  xzr, [sp, #24]
    mov  x0, 2
    mov  x1, sp
    mov  x2, xzr
    mov  x3, 8
    mov  x8, 134
    svc  0
    add  sp, sp, #48

    ldr x0, [sp]
    add x1, sp, 8

    adrp x2, .L0
    add  x2, x2, :lo12:.L0
    adrp x3, .L49
    add  x3, x3, :lo12:.L49
    str  x2, [x3]
    adrp x2, .L50
    add  x2, x2, :lo12:.L50
    mov  w3, 30
    str  w3, [x2]
    adrp x2, .L53
    add  x2, x2, :lo12:.L53
    mov  w3, 0x7fff
    movk w3, 0xffff, lsl 16
    str  w3, [x2]
    mov  x19, x0
    mov  x20, x1
    mov  x21, 1

.L92:
    cmp  x21, x19
    b.ge .L99
    ldr  x22, [x20, x21, lsl 3]
    adrp x0, .L17
    add  x0, x0, :lo12:.L17
    mov  x1, x22
    bl   .L140
    cbnz w0, .L93
    adrp x0, .L18
    add  x0, x0, :lo12:.L18
    mov  x1, x22
    bl   .L140
    cbnz w0, .L94
    adrp x0, .L19
    add  x0, x0, :lo12:.L19
    mov  x1, x22
    bl   .L140
    cbnz w0, .L95
    adrp x0, .L20
    add  x0, x0, :lo12:.L20
    mov  x1, x22
    bl   .L140
    cbnz w0, .L96
    adrp x0, .L21
    add  x0, x0, :lo12:.L21
    mov  x1, x22
    bl   .L140
    cbnz w0, .L97
    adrp x0, .L22
    add  x0, x0, :lo12:.L22
    mov  x1, x22
    bl   .L140
    cbnz w0, .L150
    b    .L98

.L93:
    add  x21, x21, 1
    cmp  x21, x19
    b.ge .L150
    ldr  x0, [x20, x21, lsl 3]
    adrp x1, .L49
    add  x1, x1, :lo12:.L49
    str  x0, [x1]
    mov  w2, 1
    adrp x3, .L51
    add  x3, x3, :lo12:.L51
    str  w2, [x3]
    b    .L98
.L94:
    add  x21, x21, 1
    cmp  x21, x19
    b.ge .L150
    ldr  x0, [x20, x21, lsl 3]
    bl   .L141
    cmn  w0, 1
    b.eq .L147
    adrp x1, .L50
    add  x1, x1, :lo12:.L50
    str  w0, [x1]
    b    .L98
.L95:
    add  x21, x21, 1
    cmp  x21, x19
    b.ge .L150
    ldr  x0, [x20, x21, lsl 3]
    bl   .L141
    cmn  w0, 1
    b.eq .L147
    adrp x1, .L52
    add  x1, x1, :lo12:.L52
    str  w0, [x1]
    b    .L98
.L96:
    add  x21, x21, 1
    cmp  x21, x19
    b.ge .L150
    ldr  x0, [x20, x21, lsl 3]
    bl   .L141
    cmn  w0, 1
    b.eq .L147
    adrp x1, .L53
    add  x1, x1, :lo12:.L53
    str  w0, [x1]
    b    .L98
.L97:
    adrp x0, .L56
    add  x0, x0, :lo12:.L56
    mov  w1, 1
    str  w1, [x0]
.L98:
    add  x21, x21, 1
    b    .L92

.L99:
    ldr  x9, [sp]
    cmp  x9, 1
    b.ne 8f
    bl   .L167
8:  adrp x0, .L50
    ldr  w0, [x0, :lo12:.L50]
    cbz  w0, 81f
    cmp  w0, 30
    b.eq 81f
    cmp  w0, 60
    b.eq 81f
    b    .L145
81:
9:
    adrp x0, .L49
    add  x0, x0, :lo12:.L49
    ldr  x1, [x0]
    mov  x0, AT_FDCWD
    mov  x2, O_RDONLY
    mov  x3, 0
    mov  x8, SYS_openat
    svc  0
    cmp  x0, 0
    b.lt .L142
    mov  x19, x0

    mov  x0, x19
    adrp x1, .L46
    add  x1, x1, :lo12:.L46
    mov  x8, SYS_fstat
    svc  0
    cmp  x0, 0
    b.lt .L142
    adrp x1, .L46
    add  x1, x1, :lo12:.L46
    ldr  x1, [x1, 48]
    adrp x0, .L62
    add  x0, x0, :lo12:.L62
    str  x1, [x0]

    mov  x0, 0
    mov  x2, PROT_READ
    mov  x3, MAP_PRIVATE
    mov  x4, x19
    mov  x5, 0
    mov  x8, SYS_mmap
    svc  0
    tbnz x0, 63, .L142
    mov  x19, x0

    adrp x0, .L61
    add  x0, x0, :lo12:.L61
    str  x19, [x0]

    ldr  w0, [x19]
    mov  w1, 0x4142
    movk w1, 0x5044, lsl 16
    cmp  w0, w1
    b.ne .L143
    ldrh w0, [x19, 4]
    cmp  w0, 2
    b.ne .L143
    ldrh w0, [x19, 6]
    adrp x1, .L57
    add  x1, x1, :lo12:.L57
    str  w0, [x1]
    ldrh w0, [x19, 8]
    adrp x1, .L58
    add  x1, x1, :lo12:.L58
    str  w0, [x1]
    ldr  w0, [x19, 10]
    adrp x1, .L59
    add  x1, x1, :lo12:.L59
    str  w0, [x1]
    adrp x1, .L57
    add  x1, x1, :lo12:.L57
    ldr  w2, [x1]
    adrp x1, .L58
    add  x1, x1, :lo12:.L58
    ldr  w3, [x1]
    mul  w2, w2, w3
    adrp x1, .L60
    add  x1, x1, :lo12:.L60
    str  w2, [x1]

    adrp x0, .L59
    add  x0, x0, :lo12:.L59
    ldr  w0, [x0]
    adrp x4, .L50
    add  x4, x4, :lo12:.L50
    ldr  w4, [x4]
    cmp  w4, 60
    b.ne 7f
    lsl  w0, w0, 1
7:  adrp x1, .L213
    add  x1, x1, :lo12:.L213
    str  w0, [x1]

    adrp x0, .L57
    ldr  w0, [x0, :lo12:.L57]
    cbz  w0, .L143
    adrp x0, .L58
    ldr  w0, [x0, :lo12:.L58]
    cbz  w0, .L143
    adrp x0, .L59
    ldr  w0, [x0, :lo12:.L59]
    cbz  w0, .L143

    adrp x0, .L60
    ldr  w0, [x0, :lo12:.L60]
    adrp x1, .L59
    ldr  w1, [x1, :lo12:.L59]
    mul  x1, x0, x1
    add  x1, x1, 14
    adrp x2, .L63
    str  x1, [x2, :lo12:.L63]
    adrp x2, .L62
    ldr  x2, [x2, :lo12:.L62]
    cmp  x1, x2
    b.ne .L144

    bl   .L130
    bl   .L123

    adrp x0, .L52
    add  x0, x0, :lo12:.L52
    ldr  w1, [x0]
    adrp x2, .L213
    add  x2, x2, :lo12:.L213
    ldr  w3, [x2]
    cmp  w1, w3
    b.lo 1f
    b    .L146
1:  str  w1, [x0]
    adrp x2, .L55
    add  x2, x2, :lo12:.L55
    str  w1, [x2]
    adrp x2, .L53
    add  x2, x2, :lo12:.L53
    ldr  w4, [x2]
    add  w4, w4, w1
    cmp  w4, w3
    b.lo 2f
    mov  w4, w3
2:  adrp x2, .L54
    add  x2, x2, :lo12:.L54
    str  w4, [x2]

    bl   .L157

    mov  w24, 30
31: adrp x0, .L87
    add  x0, x0, :lo12:.L87
    ldr  w0, [x0]
    cbnz w0, 32f
    adrp x1, .L48
    add  x1, x1, :lo12:.L48
    str  xzr, [x1]
    mov  w0, 10
    lsl  x0, x0, 20
    str  x0, [x1, 8]
    mov  x0, 0
    mov  x8, SYS_nanosleep
    svc  0
    subs w24, w24, 1
    b.ne 31b
32:
    bl   .L166

    adrp x0, .L56
    add  x0, x0, :lo12:.L56
    ldr  w0, [x0]
    cbnz w0, 30f
    mov  x0, 1
    adrp x1, .L2
    add  x1, x1, :lo12:.L2
    mov  x2, s_hide_len
    bl   .L148
30:

    adrp x0, .L56
    add  x0, x0, :lo12:.L56
    ldr  w0, [x0]
    cbnz w0, 3f
    mov  x0, 1
    adrp x1, .L1
    add  x1, x1, :lo12:.L1
    mov  x2, s_clear_len
    bl   .L148
3:

    adrp x0, .L50
    add  x0, x0, :lo12:.L50
    ldr  w3, [x0]
    cbz  w3, .L100
    mov w0, 0xca00
    movk w0, 0x3b9a, lsl 16
    udiv x0, x0, x3
    adrp x1, .L64
    add  x1, x1, :lo12:.L64
    str  x0, [x1]
    mov  x0, CLOCK_MONOTONIC
    adrp x1, .L47
    add  x1, x1, :lo12:.L47
    mov  x8, SYS_clock_gettime
    svc  0
    adrp x1, .L47
    add  x1, x1, :lo12:.L47
    ldr  x2, [x1]
    mov w3, 0xca00
    movk w3, 0x3b9a, lsl 16
    mul  x2, x2, x3
    ldr  x3, [x1, 8]
    add  x2, x2, x3
    adrp x1, .L65
    add  x1, x1, :lo12:.L65
    str  x2, [x1]
.L100:

.L101:
    bl   .L124
    adrp x0, .L55
    add  x0, x0, :lo12:.L55
    ldr  w1, [x0]
    adrp x2, .L54
    add  x2, x2, :lo12:.L54
    ldr  w3, [x2]
    cmp  w1, w3
    b.hs .L103

    adrp x4, .L50
    add  x4, x4, :lo12:.L50
    ldr  w4, [x4]
    cmp  w4, 60
    b.ne 8f
    lsr  w1, w1, 1
8:
    adrp x0, .L60
    add  x0, x0, :lo12:.L60
    ldr  w2, [x0]
    mul  x2, x2, x1
    adrp x3, .L61
    add  x3, x3, :lo12:.L61
    ldr  x3, [x3]
    add  x3, x3, x2
    add  x3, x3, 14
    mov  x19, x3

    bl   .L109
    bl   .L120

    mov  x0, 1
    adrp x1, .L43
    add  x1, x1, :lo12:.L43
    mov  x2, x20
    sub  x2, x2, x1
    bl   .L148

    adrp x0, .L50
    add  x0, x0, :lo12:.L50
    ldr  w0, [x0]
    cbz  w0, .L102
    mov  x0, CLOCK_MONOTONIC
    adrp x1, .L47
    add  x1, x1, :lo12:.L47
    mov  x8, SYS_clock_gettime
    svc  0
    adrp x1, .L47
    add  x1, x1, :lo12:.L47
    ldr  x2, [x1]
    mov w3, 0xca00
    movk w3, 0x3b9a, lsl 16
    mul  x2, x2, x3
    ldr  x3, [x1, 8]
    add  x2, x2, x3
    adrp x1, .L55
    add  x1, x1, :lo12:.L55
    ldr  w3, [x1]
    adrp x1, .L52
    add  x1, x1, :lo12:.L52
    ldr  w4, [x1]
    sub  w3, w3, w4
    add  w3, w3, 1
    adrp x1, .L64
    add  x1, x1, :lo12:.L64
    ldr  x4, [x1]
    mul  x3, x4, x3
    adrp x1, .L65
    add  x1, x1, :lo12:.L65
    ldr  x4, [x1]
    add  x3, x3, x4
    subs x3, x3, x2
    b.le .L102
    mov w4, 0xca00
    movk w4, 0x3b9a, lsl 16
    udiv x5, x3, x4
    msub x6, x5, x4, x3
    adrp x1, .L48
    add  x1, x1, :lo12:.L48
    str  x5, [x1]
    str  x6, [x1, 8]
    adrp x2, .L48
    add  x2, x2, :lo12:.L48
    mov  x0, 1
    mov  x1, 0
    mov  x3, 0
    mov  x8, SYS_nanosleep
    svc  0
.L102:
    adrp x0, .L55
    add  x0, x0, :lo12:.L55
    ldr  w1, [x0]
    add  w1, w1, 1
    str  w1, [x0]
    b    .L101

.L103:
    adrp x0, .L56
    add  x0, x0, :lo12:.L56
    ldr  w0, [x0]
    cbnz w0, 4f
    mov  x0, 1
    adrp x1, .L4
    add  x1, x1, :lo12:.L4
    mov  x2, s_restore_len
    bl   .L148
4:  mov  x0, 0
    mov  x8, SYS_exit
    svc  0

.L104:
    stp  x29, x30, [sp, -16]!
    adrp x0, .L77
    add  x0, x0, :lo12:.L77
    ldr  w27, [x0]
    mov  w22, 0
.L105:
    adrp x0, .L75
    add  x0, x0, :lo12:.L75
    ldr  w0, [x0]
    cmp  w22, w0
    b.hs .L108

    adrp x0, .L85
    add  x0, x0, :lo12:.L85
    ldrb w26, [x0, w22, uxtw]
    mov  w1, 80
    mul  w1, w26, w1
    adrp x0, .L55
    add  x0, x0, :lo12:.L55
    ldr  w2, [x0]
    adrp x0, .L60
    add  x0, x0, :lo12:.L60
    ldr  w3, [x0]
    mul  w2, w2, w3
    add  w1, w1, w2
    adrp x0, .L61
    add  x0, x0, :lo12:.L61
    ldr  x0, [x0]
    add  x0, x0, 14
    add  x19, x0, x1

    add  x25, x19, 80
    cmp  w26, 29
    b.lo 1f
    mov  x25, x19
1:
    mov  w23, 0
.L106:
    adrp x0, .L74
    add  x0, x0, :lo12:.L74
    ldr  w0, [x0]
    cmp  w23, w0
    b.hs .L107

    adrp x0, .L82
    add  x0, x0, :lo12:.L82
    ldrb w1, [x0, w23, uxtw]
    cbz  w27, 2f
    add  w2, w1, 1
    cmp  w2, 79
    b.ls 3f
    mov  w2, 79
3:  ldrb w3, [x19, w1, uxtw]
    ldrb w4, [x19, w2, uxtw]
    ldrb w5, [x25, w1, uxtw]
    ldrb w6, [x25, w2, uxtw]
    add  w3, w3, w4
    add  w5, w5, w6
    add  w3, w3, w5
    lsr  w24, w3, 2
    b    4f
2:  ldrb w24, [x19, w1, uxtw]
4:
    mov  w0, 80
    mul  w0, w22, w0
    add  w0, w0, w23
    adrp x1, .L81
    add  x1, x1, :lo12:.L81
    strb w24, [x1, w0, uxtw]
    add  w23, w23, 1
    b    .L106

.L107:
    add  w22, w22, 1
    b    .L105
.L108:
    ldp  x29, x30, [sp], 16
    ret

.L109:
    stp  x29, x30, [sp, -16]!
    adrp x20, .L43
    add  x20, x20, :lo12:.L43
    bl   .L104

    adrp x0, .L77
    add  x0, x0, :lo12:.L77
    ldr  w27, [x0]

    adrp x0, .L56
    add  x0, x0, :lo12:.L56
    ldr  w0, [x0]
    cbnz w0, .L110

    mov  w21, -1
    mov  w22, 0
    b    .L111

.L110:
    mov  w22, 0

.L111:
    adrp x0, .L75
    add  x0, x0, :lo12:.L75
    ldr  w0, [x0]
    cmp  w22, w0
    b.hs .L118

    adrp x0, .L85
    add  x0, x0, :lo12:.L85
    ldrb w26, [x0, w22, uxtw]
    mov  w1, 80
    mul  w1, w26, w1
    adrp x0, .L55
    add  x0, x0, :lo12:.L55
    ldr  w2, [x0]
    adrp x0, .L60
    add  x0, x0, :lo12:.L60
    ldr  w3, [x0]
    mul  w2, w2, w3
    add  w1, w1, w2
    adrp x0, .L61
    add  x0, x0, :lo12:.L61
    ldr  x0, [x0]
    add  x0, x0, 14
    add  x19, x0, x1

    add  x25, x19, 80
    cmp  w26, 29
    b.lo 1f
    mov  x25, x19
1:
    mov  w0, 80
    mul  w0, w22, w0
    adrp x26, .L81
    add  x26, x26, :lo12:.L81
    add  x26, x26, w0, uxtw
    adrp x0, .L56
    add  x0, x0, :lo12:.L56
    ldr  w0, [x0]
    cbnz w0, .L112

    mov  w0, 27
    strb w0, [x20]
    mov  w0, '['
    strb w0, [x20, 1]
    add  x20, x20, 2
    adrp x0, .L76
    add  x0, x0, :lo12:.L76
    ldr  w0, [x0]
    add  w0, w0, w22
    add  w0, w0, 1
    bl   .L139
    mov  w0, ';'
    strb w0, [x20]
    mov  w0, '1'
    strb w0, [x20, 1]
    mov  w0, 'H'
    strb w0, [x20, 2]
    add  x20, x20, 3

.L112:
    mov  w23, 0

.L113:
    adrp x0, .L74
    add  x0, x0, :lo12:.L74
    ldr  w0, [x0]
    cmp  w23, w0
    b.hs .L116

    mov  w28, w23
    ldrb w28, [x26, w28, uxtw]

.L114:

    cbz  w23, 40f
    sub  w0, w23, 1
    ldrb w4, [x26, w0, uxtw]
    b    41f
40: mov  w4, w28
41:

    add  w0, w23, 1
    adrp x1, .L74
    add  x1, x1, :lo12:.L74
    ldr  w1, [x1]
    cmp  w0, w1
    b.hs 42f
    ldrb w6, [x26, w0, uxtw]
    b    43f
42: mov  w6, w28
43:

    cbz  w22, 44f
    sub  x1, x26, 80
    ldrb w7, [x1, w23, uxtw]
    b    45f
44: mov  w7, w28
45:

    add  w0, w22, 1
    adrp x1, .L75
    add  x1, x1, :lo12:.L75
    ldr  w1, [x1]
    cmp  w0, w1
    b.hs 46f
    add  x1, x26, 80
    ldrb w9, [x1, w23, uxtw]
    b    47f
46: mov  w9, w28
47:

    sub  w0, w28, w4
    cmp  w0, 0
    cneg w0, w0, mi
    sub  w1, w28, w6
    cmp  w1, 0
    cneg w1, w1, mi
    cmp  w0, w1
    csel w0, w0, w1, hs
    sub  w1, w28, w7
    cmp  w1, 0
    cneg w1, w1, mi
    cmp  w0, w1
    csel w0, w0, w1, hs
    sub  w1, w28, w9
    cmp  w1, 0
    cneg w1, w1, mi
    cmp  w0, w1
    csel w24, w0, w1, hs

    cmp  w24, 45
    b.lo 50f
    cmp  w28, 110
    b.lo 50f
    cmp  w28, 180
    b.lo 48f
    mov  w24, '*'
    b    60f
48: mov  w24, '+'
    b    60f
50:
    mov  w1, w23
    mov  w2, 7
    mul  w1, w1, w2
    mov  w2, w22
    mov  w3, 13
    madd w1, w2, w3, w1
    and  w1, w1, 3
    cmp  w28, 195
    b.lo 51f
    adrp x0, .L25
    add  x0, x0, :lo12:.L25
    ldrb w24, [x0, w1, uxtw]
    b    60f
51: cmp  w28, 155
    b.lo 52f
    adrp x0, .L26
    add  x0, x0, :lo12:.L26
    ldrb w24, [x0, w1, uxtw]
    b    60f
52: cmp  w28, 115
    b.lo 53f
    adrp x0, .L27
    add  x0, x0, :lo12:.L27
    ldrb w24, [x0, w1, uxtw]
    b    60f
53: cmp  w28, 75
    b.lo 54f
    adrp x0, .L28
    add  x0, x0, :lo12:.L28
    ldrb w24, [x0, w1, uxtw]
    b    60f
54: cmp  w28, 35
    b.lo 55f
    adrp x0, .L29
    add  x0, x0, :lo12:.L29
    ldrb w24, [x0, w1, uxtw]
    b    60f
55: cmp  w28, 8
    b.lo 56f
    mov  w24, '.'
    b    60f
56: mov  w24, ' '
60:
    adrp x0, .L56
    add  x0, x0, :lo12:.L56
    ldr  w0, [x0]
    cbnz w0, .L115

    mov  w1, 7
    mul  w1, w28, w1
    lsr  w1, w1, 8
    cmp  w1, w21
    b.eq .L115
    mov  w21, w1
    adrp x0, .L16
    add  x0, x0, :lo12:.L16
    ldr  x2, [x0]
    str  x2, [x20]
    add  x20, x20, 7
    adrp x2, .L30
    add  x2, x2, :lo12:.L30
    add  w3, w1, w1, lsl 1
    add  x2, x2, w3, uxtw
    ldrb w0, [x2]
    bl   .L139
    mov  w0, ';'
    strb w0, [x20]
    add  x20, x20, 1
    ldrb w0, [x2, 1]
    bl   .L139
    mov  w0, ';'
    strb w0, [x20]
    add  x20, x20, 1
    ldrb w0, [x2, 2]
    bl   .L139
    mov  w0, 'm'
    strb w0, [x20]
    add  x20, x20, 1

.L115:
    mov  w0, w24
    strb w0, [x20]
    add  x20, x20, 1
    add  w23, w23, 1
    b    .L113

.L116:
    adrp x0, .L56
    add  x0, x0, :lo12:.L56
    ldr  w0, [x0]
    cbz  w0, 1f
    mov  w0, 10
    strb w0, [x20]
    add  x20, x20, 1
    b    .L117
1:

    mov  w0, 27
    strb w0, [x20]
    mov  w0, '['
    strb w0, [x20, 1]
    mov  w0, 'K'
    strb w0, [x20, 2]
    add  x20, x20, 3

.L117:
    add  w22, w22, 1
    b    .L111

.L118:
    adrp x0, .L56
    add  x0, x0, :lo12:.L56
    ldr  w0, [x0]
    cbnz w0, .L119
    mov  w0, 27
    strb w0, [x20]
    mov  w0, '['
    strb w0, [x20, 1]
    mov  w0, '9'
    strb w0, [x20, 2]
    mov  w0, '9'
    strb w0, [x20, 3]
    mov  w0, '9'
    strb w0, [x20, 4]
    mov  w0, ';'
    strb w0, [x20, 5]
    mov  w0, '1'
    strb w0, [x20, 6]
    mov  w0, 'H'
    strb w0, [x20, 7]
    add  x20, x20, 8

.L119:
    ldp  x29, x30, [sp], 16
    ret

.L120:
    stp  x29, x30, [sp, -16]!
    adrp x0, .L56
    add  x0, x0, :lo12:.L56
    ldr  w0, [x0]
    cbnz w0, .L121

    adrp x0, .L78
    add  x0, x0, :lo12:.L78
    ldrh w1, [x0]
    cbz  w1, .L121

    adrp x0, .L76
    add  x0, x0, :lo12:.L76
    ldr  w2, [x0]
    adrp x0, .L75
    add  x0, x0, :lo12:.L75
    ldr  w3, [x0]
    add  w2, w2, w3
    add  w2, w2, 1
    cmp  w2, w1
    b.hi .L121
    cbz  w2, .L121

    mov  w0, 27
    strb w0, [x20]
    mov  w0, '['
    strb w0, [x20, 1]
    add  x20, x20, 2
    mov  w0, w2
    bl   .L139
    mov  w0, ';'
    strb w0, [x20]
    mov  w0, '1'
    strb w0, [x20, 1]
    mov  w0, 'H'
    strb w0, [x20, 2]
    add  x20, x20, 3

    adrp x0, .L74
    add  x0, x0, :lo12:.L74
    ldr  w4, [x0]
    sub  w4, w4, 1
    cbz  w4, .L121
    adrp x0, .L55
    add  x0, x0, :lo12:.L55
    ldr  w5, [x0]
    adrp x0, .L59
    add  x0, x0, :lo12:.L59
    ldr  w6, [x0]
    cbz  w6, .L121
    mov  w7, w5
    mul  w7, w7, w4
    udiv w7, w7, w6
    cmp  w7, w4
    b.ls 1f
    mov  w7, w4
1:
    adrp x0, .L31
    add  x0, x0, :lo12:.L31
    bl   .L122
    mov  w8, 0
2:  cmp  w8, w7
    b.hs 3f
    adrp x9, .L33
    add  x9, x9, :lo12:.L33
    ldr  w10, [x9]
    str  w10, [x20]
    add  x20, x20, 3
    add  w8, w8, 1
    b    2b
3:
    adrp x0, .L32
    add  x0, x0, :lo12:.L32
    bl   .L122
    mov  w8, w7
4:  cmp  w8, w4
    b.hs 5f
    adrp x9, .L34
    add  x9, x9, :lo12:.L34
    ldr  w10, [x9]
    str  w10, [x20]
    add  x20, x20, 3
    add  w8, w8, 1
    b    4b
5:
    mov  w0, 27
    strb w0, [x20]
    mov  w0, '['
    strb w0, [x20, 1]
    mov  w0, '9'
    strb w0, [x20, 2]
    mov  w0, '9'
    strb w0, [x20, 3]
    mov  w0, '9'
    strb w0, [x20, 4]
    mov  w0, ';'
    strb w0, [x20, 5]
    mov  w0, '1'
    strb w0, [x20, 6]
    mov  w0, 'H'
    strb w0, [x20, 7]
    add  x20, x20, 8
.L121:
    ldp  x29, x30, [sp], 16
    ret

.L122:
    ldr  x1, [x0]
    str  x1, [x20]
    ldr  x1, [x0, 8]
    str  x1, [x20, 8]
    ldrb w1, [x0, 16]
    strb w1, [x20, 16]
    ldrb w1, [x0, 17]
    strb w1, [x20, 17]
    ldrb w1, [x0, 18]
    strb w1, [x20, 18]
    add  x20, x20, 19
    ret

.L123:
    stp  x29, x30, [sp, -16]!
    adrp x0, .L74
    add  x0, x0, :lo12:.L74
    mov  w1, 80
    str  w1, [x0]
    adrp x0, .L75
    add  x0, x0, :lo12:.L75
    mov  w1, 30
    str  w1, [x0]
    adrp x0, .L76
    add  x0, x0, :lo12:.L76
    str  wzr, [x0]
    adrp x0, .L79
    add  x0, x0, :lo12:.L79
    str  wzr, [x0]
    adrp x0, .L80
    add  x0, x0, :lo12:.L80
    str  wzr, [x0]
    bl   .L128
    bl   .L124
    ldp  x29, x30, [sp], 16
    ret

.L124:
    stp  x29, x30, [sp, -16]!
    adrp x0, .L56
    add  x0, x0, :lo12:.L56
    ldr  w0, [x0]
    cbnz w0, .L126

    mov  x0, 0
    mov  x1, 0x5413
    adrp x2, .L78
    add  x2, x2, :lo12:.L78
    mov  x8, SYS_ioctl
    svc  0
    cbnz x0, .L126

    adrp x0, .L78
    add  x0, x0, :lo12:.L78
    ldrh w1, [x0]
    ldrh w2, [x0, 2]
    cbz  w1, .L126
    cbz  w2, .L126
    adrp x0, .L79
    add  x0, x0, :lo12:.L79
    ldr  w3, [x0]
    adrp x0, .L80
    add  x0, x0, :lo12:.L80
    ldr  w4, [x0]
    cmp  w1, w3
    b.ne .L125
    cmp  w2, w4
    b.eq .L126
.L125:
    adrp x0, .L79
    add  x0, x0, :lo12:.L79
    str  w1, [x0]
    adrp x0, .L80
    add  x0, x0, :lo12:.L80
    str  w2, [x0]
    bl   .L127
    mov  x0, 1
    adrp x1, .L1
    add  x1, x1, :lo12:.L1
    mov  x2, s_clear_len
    bl   .L148
.L126:
    ldp  x29, x30, [sp], 16
    ret

.L127:
    stp  x29, x30, [sp, -16]!
    sub  w9, w2, 1
    cmp  w9, 79
    b.ls 1f
    mov  w9, 79
1:  cmp  w9, 2
    b.ge 2f
    mov  w9, 2
2:  sub  w10, w1, 2
    cmp  w10, 96
    b.ls 3f
    mov  w10, 96
3:  cmp  w10, 6
    b.ge 4f
    mov  w10, w1
    cmp  w10, 1
    b.ge 4f
    mov  w10, 1
4:  add  w11, w9, w9, lsl 1
    lsr  w11, w11, 3
    cbnz w11, 5f
    mov  w11, 1
5:  lsl  w12, w11, 3
    mov  w13, 5
    udiv w12, w12, w13
    mov  w14, w10
    cmp  w14, w12
    b.ls 6f
    mov  w14, w12
6:  cmp  w14, w11
    b.hs 7f
    mov  w14, w11
    cmp  w14, w10
    b.ls 7f
    mov  w14, w10
7:  cmp  w2, 110
    b.lo 8f
    mov  w14, w11
8:  cmp  w14, w10
    b.ls 9f
    mov  w14, w10
9:  adrp x0, .L74
    add  x0, x0, :lo12:.L74
    str  w9, [x0]
    adrp x0, .L75
    add  x0, x0, :lo12:.L75
    str  w14, [x0]
    adrp x0, .L76
    add  x0, x0, :lo12:.L76
    sub  w15, w1, 1
    sub  w15, w15, w14
    lsr  w15, w15, 1
    str  w15, [x0]
    bl   .L128
    ldp  x29, x30, [sp], 16
    ret

.L128:
    adrp x0, .L74
    add  x0, x0, :lo12:.L74
    ldr  w1, [x0]
    adrp x0, .L75
    add  x0, x0, :lo12:.L75
    ldr  w2, [x0]
    adrp x6, .L82
    add  x6, x6, :lo12:.L82
    mov  w7, 0
11: cmp  w7, w1
    b.hs 13f
    cmp  w1, 1
    b.eq 12f
    sub  w8, w1, 1
    mov  w9, 79
    mul  w9, w7, w9
    udiv w9, w9, w8
    b    14f
12: mov  w9, 0
14: strb w9, [x6, w7, uxtw]
    add  w7, w7, 1
    b    11b
13: adrp x6, .L85
    add  x6, x6, :lo12:.L85
    mov  w7, 0
15: cmp  w7, w2
    b.hs .L129
    cmp  w2, 1
    b.eq 16f
    sub  w8, w2, 1
    mov  w9, 29
    mul  w9, w7, w9
    udiv w9, w9, w8
    b    17f
16: mov  w9, 0
17: strb w9, [x6, w7, uxtw]
    add  w7, w7, 1
    b    15b
.L129:
    adrp x0, .L77
    add  x0, x0, :lo12:.L77
    mov  w3, 0
    adrp x1, .L74
    add  x1, x1, :lo12:.L74
    ldr  w1, [x1]
    cmp  w1, 80
    b.lo 18f
    adrp x1, .L75
    add  x1, x1, :lo12:.L75
    ldr  w1, [x1]
    cmp  w1, 30
    b.hs 19f
18: mov  w3, 1
19: str  w3, [x0]
    ret

.L130:
    adrp x10, .L152
    add  x10, x10, :lo12:.L152
    adrp x11, .L153
    add  x11, x11, :lo12:.L153
    adrp x12, .L44
    add  x12, x12, :lo12:.L44
    mov  w0, 0
.L131:
    cmp  w0, 256
    b.hs .L138
    mov  w1, 1000
    mul  w1, w0, w1
    mov  w2, 255
    udiv w1, w1, w2
    mov  w3, 0
.L132:
    add  w4, w3, 1
    cmp  w4, 7
    b.hs .L133
    ldrh w5, [x10, w4, uxtw 1]
    cmp  w5, w1
    b.hs .L134
    add  w3, w3, 1
    b    .L132
.L133:
    mov  w3, 5
.L134:
    ldrh w5, [x10, w3, uxtw 1]
    add  w4, w3, 1
    ldrh w6, [x10, w4, uxtw 1]
    sub  w6, w6, w5
    sub  w7, w1, w5
    mov  w8, 4096
    cbz  w6, .L135
    mov  w9, 4096
    mul  w7, w7, w9
    udiv w8, w7, w6
.L135:
    mov  w9, 0
.L136:
    cmp  w9, 3
    b.hs .L137
    add  w4, w3, w3, lsl 1
    add  w4, w4, w9
    ldrb w5, [x11, w4, uxtw]
    add  w4, w4, 3
    ldrb w6, [x11, w4, uxtw]
    sub  w6, w6, w5
    mul  w6, w6, w8
    asr  w6, w6, 12
    add  w5, w5, w6
    cmp  w5, 0
    b.ge 1f
    mov  w5, 0
1:  cmp  w5, 255
    b.le 2f
    mov  w5, 255
2:  add  w4, w0, w0, lsl 1
    add  w4, w4, w9
    strb w5, [x12, w4, uxtw]
    add  w9, w9, 1
    b    .L136
.L137:
    add  w0, w0, 1
    b    .L131
.L138:
    ret

.L139:
    adrp x9, .L45
    add  x9, x9, :lo12:.L45
    add  x9, x9, 8
    mov  w10, 10
1:  udiv w11, w0, w10
    msub w12, w11, w10, w0
    add  w12, w12, '0'
    sub  x9, x9, 1
    strb w12, [x9]
    mov  w0, w11
    cbnz w0, 1b
    adrp x13, .L45
    add  x13, x13, :lo12:.L45
    add  x13, x13, 8
2:  cmp  x9, x13
    b.hs 3f
    ldrb w12, [x9]
    strb w12, [x20]
    add  x20, x20, 1
    add  x9, x9, 1
    b    2b
3:  ret

.L140:
    mov  w5, 0
1:  ldrb w2, [x0]
    ldrb w3, [x1]
    cmp  w2, w3
    b.ne 2f
    cbz  w2, 3f
    add  x0, x0, 1
    add  x1, x1, 1
    b    1b
3:  mov  w5, 1
2:  mov  w0, w5
    ret

.L141:
    mov  w5, 0
    mov  x6, x0
1:  ldrb w1, [x0]
    cbz  w1, 2f
    sub  w1, w1, '0'
    cmp  w1, 9
    b.hi 3f
    mov  w2, 10
    mul  w5, w5, w2
    add  w5, w5, w1
    add  x0, x0, 1
    b    1b
2:  cmp  x0, x6
    b.eq 3f
    mov  w0, w5
    ret
3:  mov  w0, -1
    ret

.L142:
    mov  x0, 1
    adrp x1, .L5
    add  x1, x1, :lo12:.L5
    mov  x2, s_err_open_len
    bl   .L148
    b    .L151
.L143:
    mov  x0, 1
    adrp x1, .L6
    add  x1, x1, :lo12:.L6
    mov  x2, s_err_fmt_len
    bl   .L148
    b    .L151
.L144:
    adrp x1, .L7
    add  x1, x1, :lo12:.L7
    mov  x2, s_err_size_pre_len
    bl   .L148
    adrp x0, .L63
    ldr  x0, [x0, :lo12:.L63]
    bl   .L149
    adrp x1, .L8
    add  x1, x1, :lo12:.L8
    mov  x2, s_err_size_mid_len
    bl   .L148
    adrp x0, .L62
    ldr  x0, [x0, :lo12:.L62]
    bl   .L149
    adrp x1, .L9
    add  x1, x1, :lo12:.L9
    mov  x2, s_err_nl_len
    bl   .L148
    b    .L151
.L145:
    adrp x1, .L10
    add  x1, x1, :lo12:.L10
    mov  x2, s_err_fps_len
    bl   .L148
    b    .L151
.L146:
    adrp x1, .L11
    add  x1, x1, :lo12:.L11
    mov  x2, s_err_start_pre_len
    bl   .L148
    adrp x0, .L52
    ldr  w0, [x0, :lo12:.L52]
    bl   .L149
    adrp x1, .L12
    add  x1, x1, :lo12:.L12
    mov  x2, s_err_start_mid_len
    bl   .L148
    adrp x0, .L59
    ldr  w0, [x0, :lo12:.L59]
    bl   .L149
    adrp x1, .L13
    add  x1, x1, :lo12:.L13
    mov  x2, s_err_start_post_len
    bl   .L148
    b    .L151

.L147:
    mov  x0, 1
    adrp x1, .L15
    add  x1, x1, :lo12:.L15
    mov  x2, s_err_num_len
    bl   .L148
    b    .L151

.L148:
    cbz  x2, .L207
.L205:
    mov  x0, 1
    mov  x8, SYS_write
    svc  0
    cmp  x0, 0
    b.gt .L206
    cmn  x0, 4
    b.eq .L205
    ret
.L206:
    add  x1, x1, x0
    sub  x2, x2, x0
    cbnz x2, .L205
.L207:
    ret

.L210:
    adrp x0, .L56
    add  x0, x0, :lo12:.L56
    ldr  w0, [x0]
    cbnz w0, .L211
    adrp x1, .L4
    add  x1, x1, :lo12:.L4
    mov  x2, s_restore_len
    bl   .L148
.L211:
    mov  x0, 130
    mov  x8, SYS_exit
    svc  0

.L149:
    stp  x29, x30, [sp, -32]!
    mov  x29, sp
    adrp x9, .L45
    add  x9, x9, :lo12:.L45
    add  x9, x9, 40
    mov  x10, 10
1:  udiv x11, x0, x10
    msub x12, x11, x10, x0
    add  x12, x12, '0'
    sub  x9, x9, 1
    strb w12, [x9]
    mov  x0, x11
    cbnz x0, 1b
    adrp x1, .L45
    add  x1, x1, :lo12:.L45
    add  x1, x1, 40
    sub  x2, x1, x9
    mov  x1, x9
    bl   .L148
    ldp  x29, x30, [sp], 32
    ret
.L150:
    mov  x0, 1
    adrp x1, .L14
    add  x1, x1, :lo12:.L14
    mov  x2, s_usage_len
    bl   .L148
.L151:
    mov  x0, 1
    mov  x8, SYS_exit
    svc  0

    .section .text
    .align 1
.L152:
    .hword 0,180,380,580,750,880,1000
.L153:
    .byte 59,10,10, 122,31,31, 181,70,46, 217,130,74
    .byte 232,176,106, 242,217,168, 251,243,226

    .text
    .balign 4
.if WITH_AUDIO
.L154:
    stp  x29, x30, [sp, -16]!
    adrp x0, .L50
    add  x0, x0, :lo12:.L50
    ldr  w0, [x0]
    cbz  w0, .L156

    adrp x0, .L23
    add  x0, x0, :lo12:.L23
.L155:
    mov  x1, x0
    mov  x0, AT_FDCWD
    mov  x2, O_RDONLY
    mov  x3, 0
    mov  x8, SYS_openat
    svc  0
    cmp  x0, 0
    b.lt .L156
    mov  x9, x0

    mov  x0, x9
    adrp x1, .L46
    add  x1, x1, :lo12:.L46
    mov  x8, SYS_fstat
    svc  0
    cmp  x0, 0
    b.lt .L156

    adrp x1, .L46
    add  x1, x1, :lo12:.L46
    ldr  x1, [x1, 48]
    mov  x0, 0
    mov  x2, PROT_READ
    mov  x3, MAP_PRIVATE
    mov  x4, x9
    mov  x5, 0
    mov  x8, SYS_mmap
    svc  0
    tbnz x0, 63, .L156

    adrp x1, .L66
    add  x1, x1, :lo12:.L66
    str  x0, [x1]
    adrp x1, .L46
    add  x1, x1, :lo12:.L46
    ldr  x1, [x1, 48]
    adrp x2, .L67
    add  x2, x2, :lo12:.L67
    str  x1, [x2]

    adrp x1, .L50
    add  x1, x1, :lo12:.L50
    ldr  w1, [x1]
    mov  w2, 24000
    udiv w2, w2, w1
    lsl  w2, w2, 1
    adrp x3, .L83
    add  x3, x3, :lo12:.L83
    str  w2, [x3]
    mov  w2, 48000
    udiv w2, w2, w1
    adrp x3, .L69
    add  x3, x3, :lo12:.L69
    str  w2, [x3]

    adrp x1, .L52
    add  x1, x1, :lo12:.L52
    ldr  w1, [x1]
    adrp x3, .L83
    add  x3, x3, :lo12:.L83
    ldr  w2, [x3]
    mul  w3, w1, w2
    adrp x4, .L66
    add  x4, x4, :lo12:.L66
    ldr  x5, [x4]
    add  x5, x5, x3
    str  x5, [x4]
    adrp x4, .L67
    add  x4, x4, :lo12:.L67
    ldr  x6, [x4]
    sub  x6, x6, x3
    str  x6, [x4]
    adrp x4, .L68
    add  x4, x4, :lo12:.L68
    str  xzr, [x4]

    adrp x0, .L72
    add  x0, x0, :lo12:.L72
    bl   AAudio_createStreamBuilder
    cbnz w0, .L156
    adrp x19, .L72
    add  x19, x19, :lo12:.L72
    ldr  x0, [x19]
    cbz  x0, .L156
    mov  w1, 0
    bl   AAudioStreamBuilder_setDirection
    ldr  x0, [x19]
    mov  w1, 1
    bl   AAudioStreamBuilder_setFormat
    ldr  x0, [x19]
    mov  w1, 2
    bl   AAudioStreamBuilder_setChannelCount
    ldr  x0, [x19]
    mov  w1, 48000
    bl   AAudioStreamBuilder_setSampleRate
    ldr  x0, [x19]
    mov  w1, 10
    bl   AAudioStreamBuilder_setPerformanceMode
    ldr  x0, [x19]
    adrp x1, .L71
    add  x1, x1, :lo12:.L71
    bl   AAudioStreamBuilder_openStream
    mov  w20, w0
    ldr  x0, [x19]
    bl   AAudioStreamBuilder_delete
    cbnz w20, .L156
    adrp x0, .L71
    add  x0, x0, :lo12:.L71
    ldr  x0, [x0]
    cbz  x0, .L156
    bl   AAudioStream_requestStart
    cbnz w0, .L156

    adrp x1, .L48
    add  x1, x1, :lo12:.L48
    str  xzr, [x1]
    mov  w0, 120
    lsl  x0, x0, 20
    str  x0, [x1, 8]
    mov  x0, 0
    mov  x8, SYS_nanosleep
    svc  0
    adrp x0, .L86
    add  x0, x0, :lo12:.L86
    str  wzr, [x0]
    adrp x0, .L70
    add  x0, x0, :lo12:.L70
    mov  w1, 1
    str  w1, [x0]
.L156:
    ldp  x29, x30, [sp], 16
    ret

.L157:

    mov  x0, 17
    mov  x1, 0
    mov  x2, 0
    mov  x3, 0
    mov  x4, 0
    mov  x8, 220
    svc  0
    cbnz x0, .L158
    bl   .L154
    adrp x0, .L87
    add  x0, x0, :lo12:.L87
    mov  w1, 1
    str  w1, [x0]
1:  bl   .L159
    adrp x0, .L70
    add  x0, x0, :lo12:.L70
    ldr  w0, [x0]
    cbz  w0, 2f
    adrp x0, .L68
    add  x0, x0, :lo12:.L68
    ldr  x0, [x0]
    adrp x1, .L67
    add  x1, x1, :lo12:.L67
    ldr  x1, [x1]
    cmp  x0, x1
    b.lo 1b
2:  mov  x0, 0
    mov  x8, SYS_exit
    svc  0
.L158:
    ret

.L159:
    stp  x29, x30, [sp, -16]!
    adrp x0, .L70
    add  x0, x0, :lo12:.L70
    ldr  w0, [x0]
    cbz  w0, .L163
    adrp x0, .L71
    add  x0, x0, :lo12:.L71
    ldr  x0, [x0]
    cbz  x0, .L163

    adrp x9, .L66
    add  x9, x9, :lo12:.L66
    ldr  x9, [x9]
    adrp x10, .L68
    add  x10, x10, :lo12:.L68
    ldr  x11, [x10]
    add  x9, x9, x11
    adrp x12, .L67
    add  x12, x12, :lo12:.L67
    ldr  x12, [x12]
    sub  x12, x12, x11
    adrp x13, .L69
    add  x13, x13, :lo12:.L69
    ldr  w13, [x13]
    lsr  w14, w13, 1
    lsl  w15, w14, 1
    cmp  x12, x15
    b.hs 1f
    lsr  w14, w12, 1
    cbz  w14, .L163
1:  adrp x10, .L84
    add  x10, x10, :lo12:.L84
    mov  w11, w14
2:  ldrh w12, [x9], 2
    strh w12, [x10], 2
    strh w12, [x10], 2
    strh w12, [x10], 2
    strh w12, [x10], 2
    subs w11, w11, 1
    b.ne 2b

    adrp x10, .L68
    add  x10, x10, :lo12:.L68
    ldr  x11, [x10]
    lsl  w12, w14, 1
    add  x11, x11, x12
    str  x11, [x10]

    adrp x1, .L84
    add  x1, x1, :lo12:.L84
    lsl  w2, w14, 1
    cbz  w2, .L163
    adrp x0, .L71
    add  x0, x0, :lo12:.L71
    ldr  x0, [x0]
    mov  x3, 1000
    lsl  x3, x3, 20
    bl   AAudioStream_write
    cmp  x0, 0
    b.gt .L161
.L160:
    adrp x0, .L86
    add  x0, x0, :lo12:.L86
    ldr  w1, [x0]
    add  w1, w1, 1
    str  w1, [x0]
    cmp  w1, 40
    b.hs .L162

    adrp x1, .L48
    add  x1, x1, :lo12:.L48
    str  xzr, [x1]
    mov  w0, 30
    lsl  x0, x0, 20
    str  x0, [x1, 8]
    mov  x0, 0
    mov  x8, SYS_nanosleep
    svc  0
    b    .L164
.L161:
    adrp x0, .L86
    add  x0, x0, :lo12:.L86
    str  wzr, [x0]
    b    .L164
.L162:
    adrp x0, .L70
    add  x0, x0, :lo12:.L70
    str  wzr, [x0]
.L163:
.L164:
    ldp  x29, x30, [sp], 16
    ret
.else
.L154:
    ret
.L157:
    adrp x0, .L87
    add  x0, x0, :lo12:.L87
    mov  w1, 1
    str  w1, [x0]
    ret
.L159:
    ret
.endif

.L165:
    mov  x0, 1
    adrp x1, .L3
    add  x1, x1, :lo12:.L3
    mov  x2, s_show_len
    bl   .L148
    mov  x0, 0
    mov  x8, SYS_exit
    svc  0

.L166:
    stp  x29, x30, [sp, -16]!
    adrp x0, .L165
    add  x0, x0, :lo12:.L165
    adrp x1, .L88
    add  x1, x1, :lo12:.L88
    str  x0, [x1]
    str  xzr, [x1, 8]
    str  xzr, [x1, 16]
    str  xzr, [x1, 24]
    mov  x0, 2
    mov  x2, 0
    mov  x3, 8
    mov  x8, 134
    svc  0
    adrp x0, .L165
    add  x0, x0, :lo12:.L165
    adrp x1, .L88
    add  x1, x1, :lo12:.L88
    str  x0, [x1]
    str  xzr, [x1, 8]
    str  xzr, [x1, 16]
    str  xzr, [x1, 24]
    mov  x0, 15
    mov  x2, 0
    mov  x3, 8
    mov  x8, 134
    svc  0
    ldp  x29, x30, [sp], 16
    ret

.L167:
    stp  x29, x30, [sp, -16]!
    mov  x0, 0
    mov  x1, 0x5401
    adrp x2, .L90
    add  x2, x2, :lo12:.L90
    mov  x8, SYS_ioctl
    svc  0
    adrp x0, .L90
    add  x0, x0, :lo12:.L90
    adrp x1, .L91
    add  x1, x1, :lo12:.L91
    mov  x2, 0
1:  ldr  x3, [x0, x2, lsl 3]
    str  x3, [x1, x2, lsl 3]
    add  x2, x2, 1
    cmp  x2, 8
    b.lo 1b
    adrp x1, .L91
    add  x1, x1, :lo12:.L91
    ldr  w3, [x1, 12]
    mov  w4, 10
    bic  w3, w3, w4
    str  w3, [x1, 12]
    mov  w4, 1
    strb w4, [x1, 23]
    strb wzr, [x1, 22]
    mov  x0, 0
    mov  x1, 0x5402
    adrp x2, .L91
    add  x2, x2, :lo12:.L91
    mov  x8, SYS_ioctl
    svc  0
    adrp x3, .L89
    add  x3, x3, :lo12:.L89
    str  wzr, [x3]

.L168:
    adrp x1, .L1
    add  x1, x1, :lo12:.L1
    mov  x2, s_clear_len
    bl   .L179
    adrp x1, .L36
    add  x1, x1, :lo12:.L36
    mov  x2, s_title_len
    bl   .L179

    adrp x3, .L89
    add  x3, x3, :lo12:.L89
    ldr  w4, [x3]
    cmp  w4, 0
    b.ne 1f
    adrp x1, .L37
    add  x1, x1, :lo12:.L37
    b    2f
1:  adrp x1, .L38
    add  x1, x1, :lo12:.L38
2:  mov  x2, 2
    bl   .L179
    adrp x1, .L39
    add  x1, x1, :lo12:.L39
    mov  x2, s_o1_len
    bl   .L179

    adrp x3, .L89
    add  x3, x3, :lo12:.L89
    ldr  w4, [x3]
    cmp  w4, 1
    b.ne 3f
    adrp x1, .L37
    add  x1, x1, :lo12:.L37
    b    4f
3:  adrp x1, .L38
    add  x1, x1, :lo12:.L38
4:  mov  x2, 2
    bl   .L179
    adrp x1, .L40
    add  x1, x1, :lo12:.L40
    mov  x2, s_o2_len
    bl   .L179

    adrp x3, .L89
    add  x3, x3, :lo12:.L89
    ldr  w4, [x3]
    cmp  w4, 2
    b.ne 5f
    adrp x1, .L37
    add  x1, x1, :lo12:.L37
    b    6f
5:  adrp x1, .L38
    add  x1, x1, :lo12:.L38
6:  mov  x2, 2
    bl   .L179
    adrp x1, .L41
    add  x1, x1, :lo12:.L41
    mov  x2, s_o3_len
    bl   .L179
    adrp x1, .L42
    add  x1, x1, :lo12:.L42
    mov  x2, s_footer_len
    bl   .L179

.L169:
    adrp x1, .L73
    add  x1, x1, :lo12:.L73
    bl   .L180
    cmp  x0, 1
    b.ne .L176
    adrp x1, .L73
    add  x1, x1, :lo12:.L73
    ldrb w3, [x1]
    cmp  w3, 27
    b.eq .L170
    cmp  w3, 13
    b.eq .L173
    cmp  w3, 10
    b.eq .L173
    cmp  w3, '1'
    b.eq .L174
    cmp  w3, '2'
    b.eq .L175
    cmp  w3, '3'
    b.eq .L176
    cmp  w3, 'q'
    b.eq .L176
    b    .L169

.L170:
    adrp x1, .L73+1
    add  x1, x1, :lo12:.L73+1
    bl   .L180
    cmp  x0, 1
    b.ne .L176
    adrp x1, .L73
    add  x1, x1, :lo12:.L73
    ldrb w3, [x1, 1]
    cmp  w3, '['
    b.ne .L169
    adrp x1, .L73+2
    add  x1, x1, :lo12:.L73+2
    bl   .L180
    cmp  x0, 1
    b.ne .L176
    adrp x1, .L73
    add  x1, x1, :lo12:.L73
    ldrb w3, [x1, 2]
    cmp  w3, 'A'
    b.eq .L171
    cmp  w3, 'B'
    b.eq .L172
    b    .L169

.L171:
    adrp x3, .L89
    add  x3, x3, :lo12:.L89
    ldr  w4, [x3]
    subs w4, w4, 1
    b.pl 1f
    mov  w4, 2
1:  str  w4, [x3]
    b    .L168

.L172:
    adrp x3, .L89
    add  x3, x3, :lo12:.L89
    ldr  w4, [x3]
    add  w4, w4, 1
    cmp  w4, 3
    b.lo 1f
    mov  w4, 0
1:  str  w4, [x3]
    b    .L168

.L173:
    adrp x3, .L89
    add  x3, x3, :lo12:.L89
    ldr  w4, [x3]
    cbz  w4, .L174
    cmp  w4, 1
    b.eq .L175
    b    .L176

.L174:
    adrp x3, .L50
    add  x3, x3, :lo12:.L50
    mov  w4, 30
    str  w4, [x3]
    b    .L177
.L175:
    adrp x3, .L50
    add  x3, x3, :lo12:.L50
    mov  w4, 60
    str  w4, [x3]
    b    .L177

.L176:
    bl   .L178
    mov  x0, 0
    mov  x8, SYS_exit
    svc  0

.L177:
    bl   .L178
    ldp  x29, x30, [sp], 16
    ret

.L178:
    mov  x0, 0
    mov  x1, 0x5402
    adrp x2, .L90
    add  x2, x2, :lo12:.L90
    mov  x8, SYS_ioctl
    svc  0
    ret

.L179:
    mov  x0, 1
    bl   .L148
    ret

.L180:
    mov  x0, 0
    mov  x2, 1
    mov  x8, 63
    svc  0
    ret
