.intel_syntax noprefix
.globl _start

.equ SYS_write,           1
.equ SYS_open,            2
.equ SYS_close,           3
.equ SYS_fstat,           5
.equ SYS_mmap,            9
.equ SYS_exit,           60
.equ SYS_ioctl,          16
.equ SYS_clock_gettime, 228
.equ SYS_clock_nanosleep, 230

.equ CLOCK_MONOTONIC, 1
.equ TIMER_ABSTIME,   1
.equ PROT_READ,       1
.equ MAP_PRIVATE,     2

.equ SND_STREAM_PLAYBACK,      0
.equ SND_ACCESS_RW_INTERLEAVED, 3
.equ SND_FORMAT_S16_LE,        2

.section .rodata
.L0: .asciz "data/frames.bin"
.L1:  .asciz "assets/audio.pcm"
.L2: .asciz "data/frames60.bin"
.L3:  .asciz "default"

.L4:
    .ascii "用法: ./badapple_asm [--fps N] [--start F] [--limit N] [--plain]\n"
    .ascii "                     [--file 路径] [--pcm 路径] [--device 名字] [--no-audio]\n"
    .ascii "  --fps 0 表示不限速；--limit 0 表示一帧都不播、直接退出 0\n"
s_usage_len = . - .L4
.L5: .ascii "打不开帧数据文件\n"
s_err_open_len = . - .L5
.L6:  .ascii "帧数据格式不对（需要 BADP v2）\n"
s_err_fmt_len = . - .L6
.L7:  .ascii "帧文件长度不符：期望 "
s_err_size_pre_len = . - .L7
.L8:  .ascii "，实际 "
s_err_size_mid_len = . - .L8
.L9:  .ascii "\n"
s_err_nl_len = . - .L9
.L10: .ascii "起始帧超出总帧数："
s_err_start_pre_len = . - .L10
.L11: .ascii "，共 "
s_err_start_mid_len = . - .L11
.L12: .ascii " 帧\n"
s_err_start_post_len = . - .L12
.L13:  .ascii "fps 只能是 30、60 或 0\n"
s_err_fps_len = . - .L13
.L14:  .ascii "分辨率超出输出缓冲上限（宽×高×20 > 262144）\n"
s_err_buf_len = . - .L14
.L15:    .ascii "找不到 PCM 文件，本次静音播放\n"
s_nopcm_len = . - .L15
.L16: .ascii "音频设备打不开，本次静音播放\n"
s_alsafail_len = . - .L16

.L17: .byte ' ','.','*',35

.L18:  .word 0,180,380,580,750,880,1000
.L19:
    .byte 59,10,10,     122,31,31,     181,70,46,    217,130,74
    .byte 232,176,106,  242,217,168,  251,243,226

.L20: .byte 27,'[','3','8',';','2',';',0

.L21:   .asciz "--file"
.L22:    .asciz "--fps"
.L23:  .asciz "--start"
.L24:  .asciz "--limit"
.L25:    .asciz "--pcm"
.L26: .asciz "--device"
.L27:  .asciz "--plain"
.L28:.asciz "--no-audio"
.L29:   .asciz "--help"

.L30:   .byte 27,'[','2','J',27,'[','H'
s_clear_len = . - .L30
.L31: .byte 27,'[','0','m',10
s_restore_len = . - .L31

.L32: .ascii "\x1b[2J\x1b[H\x1b[38;2;244;223;182m  BAD APPLE!!\x1b[0m  terminal player\n\n  6572 frames   80x30   3:39\n  ------------------------------------\n  starting\n"
s_splash_len = . - .L32

.section .bss
.align 64
.L33:  .skip 262144
.L34:     .skip 768
.L35: .skip 64
.L36: .skip 160
.L37:      .skip 16
.L38:     .skip 16

.L39:  .skip 8
.L40:   .skip 8
.L41:.skip 4
.L42:.skip 4
.L43:   .skip 8
.L44:   .skip 4
.L45: .skip 4
.L46:   .skip 4
.L47: .skip 4
.L48:   .skip 4
.L49: .skip 4
.L50: .skip 4
.L51: .skip 4
.L52:     .skip 4
.L53:     .skip 4
.L54: .skip 4
.L55:   .skip 4
.L56:  .skip 8
.L57:  .skip 8
.L58:.skip 8
.L59:.skip 8
.L60:.skip 8
.L61:.skip 8
.L62:.skip 8
.L63:.skip 8
.L64: .skip 8
.L65:    .skip 8
.L66:    .skip 4

.section .text
_start:
    mov  r14, qword ptr [rsp]
    lea  r15, [rsp + 8]

    lea  rax, [rip + .L0]
    mov  qword ptr [rip + .L39], rax
    lea  rax, [rip + .L1]
    mov  qword ptr [rip + .L40], rax
    lea  rax, [rip + .L3]
    mov  qword ptr [rip + .L43], rax
    mov  dword ptr [rip + .L44], 30
    mov  dword ptr [rip + .L47], 0x7fffffff
    mov  rcx, 1

.L67:
    cmp  rcx, r14
    jae  .L77
    mov  r12, qword ptr [r15 + rcx*8]
    mov  rdi, r12
    lea  rsi, [rip + .L21]
    call .L124
    test eax, eax
    jnz  .L68
    mov  rdi, r12
    lea  rsi, [rip + .L22]
    call .L124
    test eax, eax
    jnz  .L71
    mov  rdi, r12
    lea  rsi, [rip + .L23]
    call .L124
    test eax, eax
    jnz  .L72
    mov  rdi, r12
    lea  rsi, [rip + .L24]
    call .L124
    test eax, eax
    jnz  .L73
    mov  rdi, r12
    lea  rsi, [rip + .L25]
    call .L124
    test eax, eax
    jnz  .L69
    mov  rdi, r12
    lea  rsi, [rip + .L26]
    call .L124
    test eax, eax
    jnz  .L70
    mov  rdi, r12
    lea  rsi, [rip + .L27]
    call .L124
    test eax, eax
    jnz  .L74
    mov  rdi, r12
    lea  rsi, [rip + .L28]
    call .L124
    test eax, eax
    jnz  .L75
    mov  rdi, r12
    lea  rsi, [rip + .L29]
    call .L124
    test eax, eax
    jnz  .L89
    jmp  .L89

.L68:
    inc  rcx
    cmp  rcx, r14
    jae  .L89
    mov  rax, qword ptr [r15 + rcx*8]
    mov  qword ptr [rip + .L39], rax
    mov  dword ptr [rip + .L42], 1
    jmp  .L76
.L69:
    inc  rcx
    cmp  rcx, r14
    jae  .L89
    mov  rax, qword ptr [r15 + rcx*8]
    mov  qword ptr [rip + .L40], rax
    mov  dword ptr [rip + .L41], 1
    jmp  .L76
.L70:
    inc  rcx
    cmp  rcx, r14
    jae  .L89
    mov  rax, qword ptr [r15 + rcx*8]
    mov  qword ptr [rip + .L43], rax
    jmp  .L76
.L71:
    inc  rcx
    cmp  rcx, r14
    jae  .L89
    mov  rdi, qword ptr [r15 + rcx*8]
    call .L128
    mov  dword ptr [rip + .L44], eax
    jmp  .L76
.L72:
    inc  rcx
    cmp  rcx, r14
    jae  .L89
    mov  rdi, qword ptr [r15 + rcx*8]
    call .L128
    mov  dword ptr [rip + .L45], eax
    jmp  .L76
.L73:
    inc  rcx
    cmp  rcx, r14
    jae  .L89
    mov  rdi, qword ptr [r15 + rcx*8]
    call .L128
    mov  dword ptr [rip + .L47], eax
    jmp  .L76
.L74:
    mov  dword ptr [rip + .L49], 1
    jmp  .L76
.L75:
    mov  dword ptr [rip + .L50], 1
.L76:
    inc  rcx
    jmp  .L67
.L77:

.L78:
    mov  eax, dword ptr [rip + .L44]
    test eax, eax
    jz   .L79
    cmp  eax, 30
    je   .L79
    cmp  eax, 60
    je   .L79
    jmp  .L94
.L79:
    cmp  dword ptr [rip + .L42], 0
    jne  .L80
    cmp  dword ptr [rip + .L44], 60
    jb   .L80
    lea  rax, [rip + .L2]
    mov  qword ptr [rip + .L39], rax
.L80:

    mov  eax, SYS_open
    mov  rdi, qword ptr [rip + .L39]
    xor  esi, esi
    xor  edx, edx
    syscall
    test rax, rax
    js   .L90
    mov  rbx, rax
    mov  eax, SYS_fstat
    mov  rdi, rbx
    lea  rsi, [rip + .L36]
    syscall
    test rax, rax
    js   .L90
    mov  rax, qword ptr [rip + .L36 + 48]
    mov  qword ptr [rip + .L57], rax
    mov  rsi, rax
    mov  eax, SYS_mmap
    xor  edi, edi
    mov  rdx, PROT_READ
    mov  r10, MAP_PRIVATE
    mov  r8, rbx
    xor  r9d, r9d
    syscall
    cmp  rax, -4096
    ja   .L90
    mov  qword ptr [rip + .L56], rax
    mov  rbp, rax
    mov  eax, SYS_close
    mov  rdi, rbx
    syscall

    cmp  dword ptr [rbp], 0x50444142
    jne  .L91
    cmp  word ptr [rbp + 4], 2
    jne  .L91
    movzx eax, word ptr [rbp + 6]
    mov  dword ptr [rip + .L52], eax
    movzx eax, word ptr [rbp + 8]
    mov  dword ptr [rip + .L53], eax
    mov  eax, dword ptr [rbp + 10]
    mov  dword ptr [rip + .L54], eax
    mov  ecx, dword ptr [rip + .L52]
    imul ecx, dword ptr [rip + .L53]
    mov  dword ptr [rip + .L55], ecx

    cmp  dword ptr [rip + .L52], 0
    je   .L91
    cmp  dword ptr [rip + .L53], 0
    je   .L91
    cmp  dword ptr [rip + .L54], 0
    je   .L91

    mov  eax, dword ptr [rip + .L55]
    mov  ecx, eax
    mov  eax, dword ptr [rip + .L54]
    imul rcx, rax
    add  rcx, 14
    mov  qword ptr [rip + .L58], rcx
    cmp  rcx, qword ptr [rip + .L57]
    jne  .L92

    mov  eax, dword ptr [rip + .L55]
    mov  rcx, rax
    imul rcx, rcx, 20
    cmp  rcx, 262144
    ja   .L95

    call .L107

    mov  eax, dword ptr [rip + .L45]
    cmp  eax, dword ptr [rip + .L54]
    jb   .L81
    jmp  .L93
.L81:
    mov  dword ptr [rip + .L45], eax
    mov  dword ptr [rip + .L48], eax
    add  eax, dword ptr [rip + .L47]
    jc   .L82
    cmp  eax, dword ptr [rip + .L54]
    jb   .L83
    mov  eax, dword ptr [rip + .L54]
    jmp  .L83
.L82:
    mov  eax, dword ptr [rip + .L54]
.L83:
    mov  dword ptr [rip + .L46], eax

    call .L131

    mov  ecx, dword ptr [rip + .L44]
    test ecx, ecx
    jz   .L84
    mov  eax, 1000000000
    xor  edx, edx
    div  ecx
    mov  dword ptr [rip + .L64], eax
    mov  dword ptr [rip + .L64 + 4], 0
    mov  eax, SYS_clock_gettime
    mov  edi, CLOCK_MONOTONIC
    lea  rsi, [rip + .L37]
    syscall
    mov  rax, qword ptr [rip + .L37]
    mov  rcx, 1000000000
    imul rax, rcx
    add  rax, qword ptr [rip + .L37 + 8]
    mov  qword ptr [rip + .L65], rax
.L84:

    cmp  dword ptr [rip + .L49], 0
    jne  .L85
    lea  rsi, [rip + .L30]
    mov  edx, s_clear_len
    call .L123

.L85:
    mov  eax, dword ptr [rip + .L48]
    cmp  eax, dword ptr [rip + .L46]
    jae  .L87

    call .L136

    mov  eax, dword ptr [rip + .L48]
    mov  ecx, dword ptr [rip + .L55]
    imul rax, rcx
    lea  rbx, [rbp + rax + 14]
    call .L98

    lea  rsi, [rip + .L33]
    mov  rdx, r12
    sub  rdx, rsi
    mov  eax, SYS_write
    mov  edi, 1
    syscall

    cmp  dword ptr [rip + .L44], 0
    je   .L86
    mov  eax, SYS_clock_gettime
    mov  edi, CLOCK_MONOTONIC
    lea  rsi, [rip + .L37]
    syscall
    mov  rax, qword ptr [rip + .L37]
    mov  rcx, 1000000000
    imul rax, rcx
    add  rax, qword ptr [rip + .L37 + 8]
    mov  ecx, dword ptr [rip + .L48]
    sub  ecx, dword ptr [rip + .L45]
    inc  ecx
    mov  rdx, qword ptr [rip + .L64]
    imul rdx, rcx
    add  rdx, qword ptr [rip + .L65]
    sub  rdx, rax
    jle  .L86
    mov  rax, rdx
    xor  edx, edx
    mov  rcx, 1000000000
    div  rcx
    mov  qword ptr [rip + .L38], rax
    mov  qword ptr [rip + .L38 + 8], rdx
    mov  eax, 35
    lea  rdi, [rip + .L38]
    xor  esi, esi
    syscall
.L86:
    inc  dword ptr [rip + .L48]
    jmp  .L85

.L87:
    call .L142
    cmp  dword ptr [rip + .L49], 0
    jne  .L88
    lea  rsi, [rip + .L31]
    mov  edx, s_restore_len
    call .L123
.L88:
    mov  eax, SYS_exit
    xor  edi, edi
    syscall

.L89:
    lea  rsi, [rip + .L4]
    mov  edx, s_usage_len
    call .L123
    mov  eax, SYS_exit
    mov  edi, 1
    syscall
.L90:
    lea  rsi, [rip + .L5]
    mov  edx, s_err_open_len
    call .L123
    mov  eax, SYS_exit
    mov  edi, 1
    syscall
.L91:
    lea  rsi, [rip + .L6]
    mov  edx, s_err_fmt_len
    call .L123
    mov  eax, SYS_exit
    mov  edi, 1
    syscall
.L92:
    lea  rsi, [rip + .L7]
    mov  edx, s_err_size_pre_len
    call .L123
    mov  rdi, qword ptr [rip + .L58]
    call .L96
    lea  rsi, [rip + .L8]
    mov  edx, s_err_size_mid_len
    call .L123
    mov  rdi, qword ptr [rip + .L57]
    call .L96
    lea  rsi, [rip + .L9]
    mov  edx, s_err_nl_len
    call .L123
    mov  eax, SYS_exit
    mov  edi, 1
    syscall
.L93:
    lea  rsi, [rip + .L10]
    mov  edx, s_err_start_pre_len
    call .L123
    mov  eax, dword ptr [rip + .L45]
    mov  rdi, rax
    call .L96
    lea  rsi, [rip + .L11]
    mov  edx, s_err_start_mid_len
    call .L123
    mov  eax, dword ptr [rip + .L54]
    mov  rdi, rax
    call .L96
    lea  rsi, [rip + .L12]
    mov  edx, s_err_start_post_len
    call .L123
    mov  eax, SYS_exit
    mov  edi, 1
    syscall
.L94:
    lea  rsi, [rip + .L13]
    mov  edx, s_err_fps_len
    call .L123
    mov  eax, SYS_exit
    mov  edi, 1
    syscall
.L95:
    lea  rsi, [rip + .L14]
    mov  edx, s_err_buf_len
    call .L123
    mov  eax, SYS_exit
    mov  edi, 1
    syscall

.L96:
    push rbx
    lea  rbx, [rip + .L35 + 32]
    mov  rax, rdi
    mov  rcx, 10
.L97:
    xor  edx, edx
    div  rcx
    add  dl, '0'
    dec  rbx
    mov  byte ptr [rbx], dl
    test rax, rax
    jnz  .L97
    lea  rax, [rip + .L35 + 32]
    mov  rsi, rbx
    mov  rdx, rax
    sub  rdx, rbx
    call .L123
    pop  rbx
    ret

.L98:
    lea  r12, [rip + .L33]
    mov  r13d, -1
    xor  r14d, r14d
.L99:
    cmp  r14d, dword ptr [rip + .L53]
    jae  .L106
    cmp  dword ptr [rip + .L49], 0
    jne  .L103

    mov  byte ptr [r12], 27
    mov  byte ptr [r12 + 1], '['
    add  r12, 2
    lea  eax, [r14 + 1]
    call .L118
    mov  byte ptr [r12], ';'
    mov  byte ptr [r12 + 1], '1'
    mov  byte ptr [r12 + 2], 'H'
    add  r12, 3

    xor  r15d, r15d
.L100:
    cmp  r15d, dword ptr [rip + .L52]
    jae  .L102
    movzx eax, byte ptr [rbx]
    inc  rbx

    cmp  eax, r13d
    je   .L101
    mov  r13d, eax
    mov  rcx, qword ptr [rip + .L20]
    mov  qword ptr [r12], rcx
    add  r12, 7
    lea  rcx, [rip + .L34]
    lea  rdx, [rax + rax*2]
    add  rcx, rdx
    movzx edx, byte ptr [rcx]
    mov  byte ptr [rip + .L35 + 16], dl
    movzx edx, byte ptr [rcx + 1]
    mov  byte ptr [rip + .L35 + 17], dl
    movzx edx, byte ptr [rcx + 2]
    mov  byte ptr [rip + .L35 + 18], dl
    movzx eax, byte ptr [rip + .L35 + 16]
    call .L118
    mov  byte ptr [r12], ';'
    inc  r12
    movzx eax, byte ptr [rip + .L35 + 17]
    call .L118
    mov  byte ptr [r12], ';'
    inc  r12
    movzx eax, byte ptr [rip + .L35 + 18]
    call .L118
    mov  byte ptr [r12], 'm'
    inc  r12
    mov  eax, r13d
.L101:
    shr  eax, 6
    lea  rcx, [rip + .L17]
    mov  al, byte ptr [rcx + rax]
    mov  byte ptr [r12], al
    inc  r12
    inc  r15d
    jmp  .L100
.L102:
    inc  r14d
    jmp  .L99

.L103:
    xor  r15d, r15d
.L104:
    cmp  r15d, dword ptr [rip + .L52]
    jae  .L105
    movzx eax, byte ptr [rbx]
    inc  rbx
    shr  eax, 6
    lea  rcx, [rip + .L17]
    mov  al, byte ptr [rcx + rax]
    mov  byte ptr [r12], al
    inc  r12
    inc  r15d
    jmp  .L104
.L105:
    mov  byte ptr [r12], 10
    inc  r12
    inc  r14d
    jmp  .L99
.L106:
    ret

.L107:
    xor  r8d, r8d
.L108:
    cmp  r8d, 256
    jae  .L117
    mov  eax, r8d
    imul eax, eax, 1000
    xor  edx, edx
    mov  ecx, 255
    div  ecx
    mov  r9d, eax

    xor  r10d, r10d
.L109:
    lea  eax, [r10 + 1]
    cmp  eax, 7
    jae  .L110
    lea  rcx, [rip + .L18]
    movzx edx, word ptr [rcx + rax*2]
    cmp  edx, r9d
    jae  .L111
    inc  r10d
    jmp  .L109
.L110:
    mov  r10d, 5
.L111:
    lea  rcx, [rip + .L18]
    movzx esi, word ptr [rcx + r10*2]
    movzx edi, word ptr [rcx + r10*2 + 2]
    mov  r11d, edi
    sub  r11d, esi
    mov  ecx, r9d
    sub  ecx, esi
    mov  eax, 4096
    test r11d, r11d
    jz   .L112
    imul ecx, ecx, 4096
    mov  eax, ecx
    xor  edx, edx
    div  r11d
.L112:
    mov  r11d, eax

    xor  esi, esi
.L113:
    cmp  esi, 3
    jae  .L116
    lea  rcx, [rip + .L19]
    lea  edi, [r10 + r10*2]
    add  edi, esi
    movzx eax, byte ptr [rcx + rdi]
    movzx edx, byte ptr [rcx + rdi + 3]
    sub  edx, eax
    imul edx, r11d
    sar  edx, 12
    add  eax, edx
    test eax, eax
    jns  .L114
    xor  eax, eax
.L114:
    cmp  eax, 255
    jle  .L115
    mov  eax, 255
.L115:
    lea  rcx, [rip + .L34]
    lea  edi, [r8 + r8*2]
    add  edi, esi
    mov  byte ptr [rcx + rdi], al
    inc  esi
    jmp  .L113
.L116:
    inc  r8d
    jmp  .L108
.L117:
    ret

.L118:

    lea  r10, [rip + .L35 + 8]
    mov  ecx, 10
    test eax, eax
    jnz  .L119
    dec  r10
    mov  byte ptr [r10], '0'
    jmp  .L120
.L119:
    xor  edx, edx
    div  ecx
    add  dl, '0'
    dec  r10
    mov  byte ptr [r10], dl
    test eax, eax
    jnz  .L119
.L120:
    lea  r11, [rip + .L35 + 8]
.L121:
    cmp  r10, r11
    jae  .L122
    mov  al, byte ptr [r10]
    mov  byte ptr [r12], al
    inc  r12
    inc  r10
    jmp  .L121
.L122:
    ret

.L123:
    mov  eax, SYS_write
    mov  edi, 1
    syscall
    ret

.L124:
    xor  eax, eax
.L125:
    mov  dl, byte ptr [rdi]
    cmp  dl, byte ptr [rsi]
    jne  .L127
    test dl, dl
    je   .L126
    inc  rdi
    inc  rsi
    jmp  .L125
.L126:
    mov  eax, 1
.L127:
    ret

.L128:
    xor  eax, eax
.L129:
    movzx edx, byte ptr [rdi]
    sub  edx, '0'
    cmp  edx, 9
    ja   .L130
    imul eax, eax, 10
    add  eax, edx
    inc  rdi
    jmp  .L129
.L130:
    ret

.L131:
    sub  rsp, 8
    cmp  dword ptr [rip + .L50], 0
    jne  .L132

    mov  eax, SYS_open
    mov  rdi, qword ptr [rip + .L40]
    xor  esi, esi
    xor  edx, edx
    syscall
    test rax, rax
    js   .L133
    mov  rbx, rax
    mov  eax, SYS_fstat
    mov  rdi, rbx
    lea  rsi, [rip + .L36]
    syscall
    test rax, rax
    js   .L134
    mov  rsi, qword ptr [rip + .L36 + 48]
    test rsi, rsi
    jz   .L134
    mov  eax, SYS_mmap
    xor  edi, edi
    mov  rdx, PROT_READ
    mov  r10, MAP_PRIVATE
    mov  r8, rbx
    xor  r9d, r9d
    syscall
    cmp  rax, -4096
    ja   .L134
    mov  qword ptr [rip + .L59], rax
    mov  qword ptr [rip + .L60], rsi
    mov  eax, SYS_close
    mov  rdi, rbx
    syscall

    lea  rdi, [rip + .L62]
    mov  rsi, qword ptr [rip + .L43]
    mov  edx, SND_STREAM_PLAYBACK
    xor  ecx, ecx
    call snd_pcm_open@PLT
    test eax, eax
    js   .L135

    lea  rdi, [rip + .L63]
    call snd_pcm_hw_params_malloc@PLT
    test eax, eax
    js   .L135
    mov  rdi, qword ptr [rip + .L62]
    mov  rsi, qword ptr [rip + .L63]
    call snd_pcm_hw_params_any@PLT
    test eax, eax
    js   .L135
    mov  rdi, qword ptr [rip + .L62]
    mov  rsi, qword ptr [rip + .L63]
    mov  edx, SND_ACCESS_RW_INTERLEAVED
    call snd_pcm_hw_params_set_access@PLT
    mov  rdi, qword ptr [rip + .L62]
    mov  rsi, qword ptr [rip + .L63]
    mov  edx, SND_FORMAT_S16_LE
    call snd_pcm_hw_params_set_format@PLT
    mov  rdi, qword ptr [rip + .L62]
    mov  rsi, qword ptr [rip + .L63]
    mov  edx, 1
    call snd_pcm_hw_params_set_channels@PLT
    mov  dword ptr [rip + .L66], 24000
    mov  rdi, qword ptr [rip + .L62]
    mov  rsi, qword ptr [rip + .L63]
    lea  rdx, [rip + .L66]
    xor  ecx, ecx
    call snd_pcm_hw_params_set_rate_near@PLT
    mov  rdi, qword ptr [rip + .L62]
    mov  rsi, qword ptr [rip + .L63]
    call snd_pcm_hw_params@PLT
    test eax, eax
    js   .L135
    mov  rdi, qword ptr [rip + .L63]
    call snd_pcm_hw_params_free@PLT
    mov  rdi, qword ptr [rip + .L62]
    call snd_pcm_prepare@PLT
    test eax, eax
    js   .L135
    mov  dword ptr [rip + .L51], 1

    mov  ecx, dword ptr [rip + .L44]
    test ecx, ecx
    jz   .L132
    mov  eax, 24000
    xor  edx, edx
    div  ecx
    mov  ecx, dword ptr [rip + .L45]
    imul ecx, eax
    shl  ecx, 1
    mov  qword ptr [rip + .L61], rcx
.L132:
    add  rsp, 8
    ret

.L133:
    lea  rsi, [rip + .L15]
    mov  edx, s_nopcm_len
    call .L123
    add  rsp, 8
    ret
.L134:
    mov  eax, SYS_close
    mov  rdi, rbx
    syscall
    jmp  .L133
.L135:
    lea  rsi, [rip + .L16]
    mov  edx, s_alsafail_len
    call .L123
    mov  rdi, qword ptr [rip + .L62]
    test rdi, rdi
    jz   .L132
    call snd_pcm_close@PLT
    mov  qword ptr [rip + .L62], 0
    add  rsp, 8
    ret

.L136:
    sub  rsp, 8
    cmp  dword ptr [rip + .L51], 0
    je   .L141
    mov  ecx, dword ptr [rip + .L44]
    test ecx, ecx
    jz   .L141
    mov  eax, 24000
    xor  edx, edx
    div  ecx
    mov  r12d, eax
.L137:
    test r12d, r12d
    jz   .L141
    mov  rsi, qword ptr [rip + .L59]
    add  rsi, qword ptr [rip + .L61]
    mov  rdi, qword ptr [rip + .L62]
    mov  edx, r12d
    call snd_pcm_writei@PLT
    test eax, eax
    js   .L138
    mov  ecx, eax
    shl  ecx, 1
    add  qword ptr [rip + .L61], rcx
    mov  rcx, qword ptr [rip + .L61]
    cmp  rcx, qword ptr [rip + .L60]
    jae  .L140
    sub  r12d, eax
    jmp  .L137
.L138:
    cmp  eax, -32
    jne  .L139
    mov  rdi, qword ptr [rip + .L62]
    call snd_pcm_prepare@PLT
    jmp  .L137
.L139:
    mov  dword ptr [rip + .L51], 0
    add  rsp, 8
    ret
.L140:
    mov  dword ptr [rip + .L51], 0
.L141:
    add  rsp, 8
    ret

.L142:
    sub  rsp, 8
    cmp  dword ptr [rip + .L51], 0
    je   .L143
    mov  rdi, qword ptr [rip + .L62]
    call snd_pcm_drain@PLT
    mov  rdi, qword ptr [rip + .L62]
    call snd_pcm_close@PLT
    mov  dword ptr [rip + .L51], 0
.L143:
    add  rsp, 8
    ret
