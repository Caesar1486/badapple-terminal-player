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

.section .text
.L0: .asciz "data/frames.bin"
.L1:  .asciz "assets/audio.pcm"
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
.L17: .ascii "参数值必须是非负十进制整数\n"
s_err_num_len = . - .L17
.L18: .ascii "打不开 PCM 文件\n"
s_err_pcm_len = . - .L18
.L19: .ascii "音频设备打不开\n"
s_err_dev_len = . - .L19

.L20: .byte ' ','.',':','-','=','+','*',35

.L21:  .word 0,180,380,580,750,880,1000
.L22:
    .byte 59,10,10,     122,31,31,     181,70,46,    217,130,74
    .byte 232,176,106,  242,217,168,  251,243,226

.L23: .byte 27,'[','3','8',';','2',';',0

.L24:   .asciz "--file"
.L25:    .asciz "--fps"
.L26:  .asciz "--start"
.L27:  .asciz "--limit"
.L28:    .asciz "--pcm"
.L29: .asciz "--device"
.L30:  .asciz "--plain"
.L31:.asciz "--no-audio"
.L32:   .asciz "--help"

.L33: .byte 27,'[','?','2','5','l'
s_hide_len = . - .L33
.L34: .byte 27,'[','2','J',27,'[','H'
s_clear_len = . - .L34
.L35: .byte 27,'[','?','2','5','h',27,'[','0','m',10
s_restore_len = . - .L35

.L36: .ascii "\x1b[2J\x1b[H\x1b[38;2;244;223;182m  BAD APPLE!!\x1b[0m  terminal player\n\n  6572 frames   80x30   3:39\n  ------------------------------------\n  starting\n"
s_splash_len = . - .L36

.section .bss
.align 64
.L37:  .skip 262144
.L38:     .skip 768
.L39: .skip 64
.L40: .skip 160
.L41:      .skip 16
.L42:     .skip 16

.L43:  .skip 8
.L44:   .skip 8
.L45:.skip 4
.L46:.skip 4
.L47:   .skip 8
.L48:   .skip 4
.L49: .skip 4
.L50:   .skip 4
.L51: .skip 4
.L52:   .skip 4
.L53: .skip 4
.L54: .skip 4
.L55: .skip 4
.L56:     .skip 4
.L57:     .skip 4
.L58: .skip 4
.L59:   .skip 4
.L60:  .skip 8
.L61:  .skip 8
.L62:.skip 8
.L63:.skip 8
.L64:.skip 8
.L65:.skip 8
.L66:.skip 8
.L67:.skip 8
.L68: .skip 8
.L69:    .skip 8
.L70:    .skip 4
.L71: .skip 4
.L207:   .skip 4

.section .text
_start:
    mov  r14, qword ptr [rsp]
    lea  r15, [rsp + 8]

    sub  rsp, 40
    lea  rax, [rip + .L201]
    mov  qword ptr [rsp], rax
    mov  qword ptr [rsp + 8], 0x04000000
    lea  rax, [rip + .L202]
    mov  qword ptr [rsp + 16], rax
    mov  qword ptr [rsp + 24], 0
    mov  eax, 13
    mov  edi, 2
    mov  rsi, rsp
    xor  edx, edx
    mov  r10d, 8
    syscall
    add  rsp, 40

    lea  rax, [rip + .L0]
    mov  qword ptr [rip + .L43], rax
    lea  rax, [rip + .L1]
    mov  qword ptr [rip + .L44], rax
    lea  rax, [rip + .L3]
    mov  qword ptr [rip + .L47], rax
    mov  dword ptr [rip + .L48], 30
    mov  dword ptr [rip + .L51], 0x7fffffff
    mov  rcx, 1

.L72:
    cmp  rcx, r14
    jae  .L82
    mov  r12, qword ptr [r15 + rcx*8]
    mov  rdi, r12
    lea  rsi, [rip + .L24]
    call .L132
    test eax, eax
    jnz  .L73
    mov  rdi, r12
    lea  rsi, [rip + .L25]
    call .L132
    test eax, eax
    jnz  .L76
    mov  rdi, r12
    lea  rsi, [rip + .L26]
    call .L132
    test eax, eax
    jnz  .L77
    mov  rdi, r12
    lea  rsi, [rip + .L27]
    call .L132
    test eax, eax
    jnz  .L78
    mov  rdi, r12
    lea  rsi, [rip + .L28]
    call .L132
    test eax, eax
    jnz  .L74
    mov  rdi, r12
    lea  rsi, [rip + .L29]
    call .L132
    test eax, eax
    jnz  .L75
    mov  rdi, r12
    lea  rsi, [rip + .L30]
    call .L132
    test eax, eax
    jnz  .L79
    mov  rdi, r12
    lea  rsi, [rip + .L31]
    call .L132
    test eax, eax
    jnz  .L80
    mov  rdi, r12
    lea  rsi, [rip + .L32]
    call .L132
    test eax, eax
    jnz  .L94
    jmp  .L94

.L73:
    inc  rcx
    cmp  rcx, r14
    jae  .L94
    mov  rax, qword ptr [r15 + rcx*8]
    mov  qword ptr [rip + .L43], rax
    mov  dword ptr [rip + .L46], 1
    jmp  .L81
.L74:
    inc  rcx
    cmp  rcx, r14
    jae  .L94
    mov  rax, qword ptr [r15 + rcx*8]
    mov  qword ptr [rip + .L44], rax
    mov  dword ptr [rip + .L45], 1
    jmp  .L81
.L75:
    inc  rcx
    cmp  rcx, r14
    jae  .L94
    mov  rax, qword ptr [r15 + rcx*8]
    mov  qword ptr [rip + .L47], rax
    mov  dword ptr [rip + .L71], 1
    jmp  .L81
.L76:
    inc  rcx
    cmp  rcx, r14
    jae  .L94
    mov  rdi, qword ptr [r15 + rcx*8]
    call .L136
    cmp  eax, -1
    je   .L95
    mov  dword ptr [rip + .L48], eax
    jmp  .L81
.L77:
    inc  rcx
    cmp  rcx, r14
    jae  .L94
    mov  rdi, qword ptr [r15 + rcx*8]
    call .L136
    cmp  eax, -1
    je   .L95
    mov  dword ptr [rip + .L49], eax
    jmp  .L81
.L78:
    inc  rcx
    cmp  rcx, r14
    jae  .L94
    mov  rdi, qword ptr [r15 + rcx*8]
    call .L136
    cmp  eax, -1
    je   .L95
    mov  dword ptr [rip + .L51], eax
    jmp  .L81
.L79:
    mov  dword ptr [rip + .L53], 1
    jmp  .L81
.L80:
    mov  dword ptr [rip + .L54], 1
.L81:
    inc  rcx
    jmp  .L72
.L82:

.L83:
    mov  eax, dword ptr [rip + .L48]
    test eax, eax
    jz   .L84
    cmp  eax, 30
    je   .L84
    cmp  eax, 60
    je   .L84
    jmp  .L102
.L84:
    cmp  dword ptr [rip + .L46], 0
    jne  .L85
.L85:

    mov  eax, SYS_open
    mov  rdi, qword ptr [rip + .L43]
    xor  esi, esi
    xor  edx, edx
    syscall
    test rax, rax
    js   .L98
    mov  rbx, rax
    mov  eax, SYS_fstat
    mov  rdi, rbx
    lea  rsi, [rip + .L40]
    syscall
    test rax, rax
    js   .L98
    mov  rax, qword ptr [rip + .L40 + 48]
    mov  qword ptr [rip + .L61], rax
    mov  rsi, rax
    mov  eax, SYS_mmap
    xor  edi, edi
    mov  rdx, PROT_READ
    mov  r10, MAP_PRIVATE
    mov  r8, rbx
    xor  r9d, r9d
    syscall
    cmp  rax, -4096
    ja   .L98
    mov  qword ptr [rip + .L60], rax
    mov  rbp, rax
    mov  eax, SYS_close
    mov  rdi, rbx
    syscall

    cmp  dword ptr [rbp], 0x50444142
    jne  .L99
    cmp  word ptr [rbp + 4], 2
    jne  .L99
    movzx eax, word ptr [rbp + 6]
    mov  dword ptr [rip + .L56], eax
    movzx eax, word ptr [rbp + 8]
    mov  dword ptr [rip + .L57], eax
    mov  eax, dword ptr [rbp + 10]
    mov  dword ptr [rip + .L58], eax
    mov  ecx, dword ptr [rip + .L56]
    imul ecx, dword ptr [rip + .L57]
    mov  dword ptr [rip + .L59], ecx

    mov  eax, dword ptr [rip + .L58]
    cmp  dword ptr [rip + .L48], 60
    jne  .L208
    shl  eax, 1
.L208:
    mov  dword ptr [rip + .L207], eax

    cmp  dword ptr [rip + .L56], 0
    je   .L99
    cmp  dword ptr [rip + .L57], 0
    je   .L99
    cmp  dword ptr [rip + .L58], 0
    je   .L99

    mov  eax, dword ptr [rip + .L59]
    mov  ecx, eax
    mov  eax, dword ptr [rip + .L58]
    imul rcx, rax
    add  rcx, 14
    mov  qword ptr [rip + .L62], rcx
    cmp  rcx, qword ptr [rip + .L61]
    jne  .L100

    mov  eax, dword ptr [rip + .L59]
    mov  rcx, rax
    imul rcx, rcx, 20
    cmp  rcx, 262144
    ja   .L103

    call .L115

    mov  eax, dword ptr [rip + .L49]
    cmp  eax, dword ptr [rip + .L207]
    jb   .L86
    jmp  .L101
.L86:
    mov  dword ptr [rip + .L49], eax
    mov  dword ptr [rip + .L52], eax
    add  eax, dword ptr [rip + .L51]
    jc   .L87
    cmp  eax, dword ptr [rip + .L207]
    jb   .L88
    mov  eax, dword ptr [rip + .L207]
    jmp  .L88
.L87:
    mov  eax, dword ptr [rip + .L207]
.L88:
    mov  dword ptr [rip + .L50], eax

    call .L140

    mov  ecx, dword ptr [rip + .L48]
    test ecx, ecx
    jz   .L89
    mov  eax, 1000000000
    xor  edx, edx
    div  ecx
    mov  dword ptr [rip + .L68], eax
    mov  dword ptr [rip + .L68 + 4], 0
    mov  eax, SYS_clock_gettime
    mov  edi, CLOCK_MONOTONIC
    lea  rsi, [rip + .L41]
    syscall
    mov  rax, qword ptr [rip + .L41]
    mov  rcx, 1000000000
    imul rax, rcx
    add  rax, qword ptr [rip + .L41 + 8]
    mov  qword ptr [rip + .L69], rax
.L89:

    cmp  dword ptr [rip + .L53], 0
    jne  .L90
    lea  rsi, [rip + .L33]
    mov  edx, s_hide_len
    call .L131
    lea  rsi, [rip + .L34]
    mov  edx, s_clear_len
    call .L131

.L90:
    mov  eax, dword ptr [rip + .L52]
    cmp  eax, dword ptr [rip + .L50]
    jae  .L92

    call .L145

    mov  eax, dword ptr [rip + .L52]
    cmp  dword ptr [rip + .L48], 60
    jne  .L209
    shr  eax, 1
.L209:
    mov  ecx, dword ptr [rip + .L59]
    imul rax, rcx
    lea  rbx, [rbp + rax + 14]
    call .L106

    lea  rsi, [rip + .L37]
    mov  rdx, r12
    sub  rdx, rsi
    call .L131

    cmp  dword ptr [rip + .L48], 0
    je   .L91
    mov  eax, SYS_clock_gettime
    mov  edi, CLOCK_MONOTONIC
    lea  rsi, [rip + .L41]
    syscall
    mov  rax, qword ptr [rip + .L41]
    mov  rcx, 1000000000
    imul rax, rcx
    add  rax, qword ptr [rip + .L41 + 8]
    mov  ecx, dword ptr [rip + .L52]
    sub  ecx, dword ptr [rip + .L49]
    inc  ecx
    mov  rdx, qword ptr [rip + .L68]
    imul rdx, rcx
    add  rdx, qword ptr [rip + .L69]
    sub  rdx, rax
    jle  .L91
    mov  rax, rdx
    xor  edx, edx
    mov  rcx, 1000000000
    div  rcx
    mov  qword ptr [rip + .L42], rax
    mov  qword ptr [rip + .L42 + 8], rdx
    mov  eax, 35
    lea  rdi, [rip + .L42]
    xor  esi, esi
    syscall
.L91:
    inc  dword ptr [rip + .L52]
    jmp  .L90

.L92:
    call .L151
    cmp  dword ptr [rip + .L53], 0
    jne  .L93
    lea  rsi, [rip + .L35]
    mov  edx, s_restore_len
    call .L131
.L93:
    mov  eax, SYS_exit
    xor  edi, edi
    syscall

.L94:
    lea  rsi, [rip + .L4]
    mov  edx, s_usage_len
    call .L131
    mov  eax, SYS_exit
    mov  edi, 1
    syscall
.L95:
    lea  rsi, [rip + .L17]
    mov  edx, s_err_num_len
    call .L131
    mov  eax, SYS_exit
    mov  edi, 1
    syscall
.L96:
    lea  rsi, [rip + .L18]
    mov  edx, s_err_pcm_len
    call .L131
    mov  eax, SYS_exit
    mov  edi, 1
    syscall
.L97:
    lea  rsi, [rip + .L19]
    mov  edx, s_err_dev_len
    call .L131
    mov  eax, SYS_exit
    mov  edi, 1
    syscall
.L98:
    lea  rsi, [rip + .L5]
    mov  edx, s_err_open_len
    call .L131
    mov  eax, SYS_exit
    mov  edi, 1
    syscall
.L99:
    lea  rsi, [rip + .L6]
    mov  edx, s_err_fmt_len
    call .L131
    mov  eax, SYS_exit
    mov  edi, 1
    syscall
.L100:
    lea  rsi, [rip + .L7]
    mov  edx, s_err_size_pre_len
    call .L131
    mov  rdi, qword ptr [rip + .L62]
    call .L104
    lea  rsi, [rip + .L8]
    mov  edx, s_err_size_mid_len
    call .L131
    mov  rdi, qword ptr [rip + .L61]
    call .L104
    lea  rsi, [rip + .L9]
    mov  edx, s_err_nl_len
    call .L131
    mov  eax, SYS_exit
    mov  edi, 1
    syscall
.L101:
    lea  rsi, [rip + .L10]
    mov  edx, s_err_start_pre_len
    call .L131
    mov  eax, dword ptr [rip + .L49]
    mov  rdi, rax
    call .L104
    lea  rsi, [rip + .L11]
    mov  edx, s_err_start_mid_len
    call .L131
    mov  eax, dword ptr [rip + .L207]
    mov  rdi, rax
    call .L104
    lea  rsi, [rip + .L12]
    mov  edx, s_err_start_post_len
    call .L131
    mov  eax, SYS_exit
    mov  edi, 1
    syscall
.L102:
    lea  rsi, [rip + .L13]
    mov  edx, s_err_fps_len
    call .L131
    mov  eax, SYS_exit
    mov  edi, 1
    syscall
.L103:
    lea  rsi, [rip + .L14]
    mov  edx, s_err_buf_len
    call .L131
    mov  eax, SYS_exit
    mov  edi, 1
    syscall

.L104:
    push rbx
    lea  rbx, [rip + .L39 + 32]
    mov  rax, rdi
    mov  rcx, 10
.L105:
    xor  edx, edx
    div  rcx
    add  dl, '0'
    dec  rbx
    mov  byte ptr [rbx], dl
    test rax, rax
    jnz  .L105
    lea  rax, [rip + .L39 + 32]
    mov  rsi, rbx
    mov  rdx, rax
    sub  rdx, rbx
    call .L131
    pop  rbx
    ret

.L106:
    lea  r12, [rip + .L37]
    mov  r13d, -1
    xor  r14d, r14d
.L107:
    cmp  r14d, dword ptr [rip + .L57]
    jae  .L114
    cmp  dword ptr [rip + .L53], 0
    jne  .L111

    mov  byte ptr [r12], 27
    mov  byte ptr [r12 + 1], '['
    add  r12, 2
    lea  eax, [r14 + 1]
    call .L126
    mov  byte ptr [r12], ';'
    mov  byte ptr [r12 + 1], '1'
    mov  byte ptr [r12 + 2], 'H'
    add  r12, 3

    xor  r15d, r15d
.L108:
    cmp  r15d, dword ptr [rip + .L56]
    jae  .L110
    movzx eax, byte ptr [rbx]
    inc  rbx

    cmp  eax, r13d
    je   .L109
    mov  r13d, eax
    mov  rcx, qword ptr [rip + .L23]
    mov  qword ptr [r12], rcx
    add  r12, 7
    lea  rcx, [rip + .L38]
    lea  rdx, [rax + rax*2]
    add  rcx, rdx
    movzx edx, byte ptr [rcx]
    mov  byte ptr [rip + .L39 + 16], dl
    movzx edx, byte ptr [rcx + 1]
    mov  byte ptr [rip + .L39 + 17], dl
    movzx edx, byte ptr [rcx + 2]
    mov  byte ptr [rip + .L39 + 18], dl
    movzx eax, byte ptr [rip + .L39 + 16]
    call .L126
    mov  byte ptr [r12], ';'
    inc  r12
    movzx eax, byte ptr [rip + .L39 + 17]
    call .L126
    mov  byte ptr [r12], ';'
    inc  r12
    movzx eax, byte ptr [rip + .L39 + 18]
    call .L126
    mov  byte ptr [r12], 'm'
    inc  r12
    mov  eax, r13d
.L109:
    shr  eax, 5
    lea  rcx, [rip + .L20]
    mov  al, byte ptr [rcx + rax]
    mov  byte ptr [r12], al
    inc  r12
    inc  r15d
    jmp  .L108
.L110:
    inc  r14d
    jmp  .L107

.L111:
    xor  r15d, r15d
.L112:
    cmp  r15d, dword ptr [rip + .L56]
    jae  .L113
    movzx eax, byte ptr [rbx]
    inc  rbx
    shr  eax, 5
    lea  rcx, [rip + .L20]
    mov  al, byte ptr [rcx + rax]
    mov  byte ptr [r12], al
    inc  r12
    inc  r15d
    jmp  .L112
.L113:
    mov  byte ptr [r12], 10
    inc  r12
    inc  r14d
    jmp  .L107
.L114:
    ret

.L115:
    xor  r8d, r8d
.L116:
    cmp  r8d, 256
    jae  .L125
    mov  eax, r8d
    imul eax, eax, 1000
    xor  edx, edx
    mov  ecx, 255
    div  ecx
    mov  r9d, eax

    xor  r10d, r10d
.L117:
    lea  eax, [r10 + 1]
    cmp  eax, 7
    jae  .L118
    lea  rcx, [rip + .L21]
    movzx edx, word ptr [rcx + rax*2]
    cmp  edx, r9d
    jae  .L119
    inc  r10d
    jmp  .L117
.L118:
    mov  r10d, 5
.L119:
    lea  rcx, [rip + .L21]
    movzx esi, word ptr [rcx + r10*2]
    movzx edi, word ptr [rcx + r10*2 + 2]
    mov  r11d, edi
    sub  r11d, esi
    mov  ecx, r9d
    sub  ecx, esi
    mov  eax, 4096
    test r11d, r11d
    jz   .L120
    imul ecx, ecx, 4096
    mov  eax, ecx
    xor  edx, edx
    div  r11d
.L120:
    mov  r11d, eax

    xor  esi, esi
.L121:
    cmp  esi, 3
    jae  .L124
    lea  rcx, [rip + .L22]
    lea  edi, [r10 + r10*2]
    add  edi, esi
    movzx eax, byte ptr [rcx + rdi]
    movzx edx, byte ptr [rcx + rdi + 3]
    sub  edx, eax
    imul edx, r11d
    sar  edx, 12
    add  eax, edx
    test eax, eax
    jns  .L122
    xor  eax, eax
.L122:
    cmp  eax, 255
    jle  .L123
    mov  eax, 255
.L123:
    lea  rcx, [rip + .L38]
    lea  edi, [r8 + r8*2]
    add  edi, esi
    mov  byte ptr [rcx + rdi], al
    inc  esi
    jmp  .L121
.L124:
    inc  r8d
    jmp  .L116
.L125:
    ret

.L126:

    lea  r10, [rip + .L39 + 8]
    mov  ecx, 10
    test eax, eax
    jnz  .L127
    dec  r10
    mov  byte ptr [r10], '0'
    jmp  .L128
.L127:
    xor  edx, edx
    div  ecx
    add  dl, '0'
    dec  r10
    mov  byte ptr [r10], dl
    test eax, eax
    jnz  .L127
.L128:
    lea  r11, [rip + .L39 + 8]
.L129:
    cmp  r10, r11
    jae  .L130
    mov  al, byte ptr [r10]
    mov  byte ptr [r12], al
    inc  r12
    inc  r10
    jmp  .L129
.L130:
    ret

.L131:
    test rdx, rdx
    jz   .L206
.L204:
    mov  eax, SYS_write
    mov  edi, 1
    syscall
    test rax, rax
    jg   .L205
    cmp  rax, -4
    je   .L204
    ret
.L205:
    add  rsi, rax
    sub  rdx, rax
    jnz  .L204
.L206:
    ret

# SIGINT：非 plain 模式先恢复光标与属性，再以 130 退出
.L201:
    cmp  dword ptr [rip + .L53], 0
    jne  .L203
    lea  rsi, [rip + .L35]
    mov  edx, s_restore_len
    call .L131
.L203:
    mov  eax, SYS_exit
    mov  edi, 130
    syscall

# rt_sigaction 要求的内核返回跳板
.L202:
    mov  eax, 15
    syscall

.L132:
    xor  eax, eax
.L133:
    mov  dl, byte ptr [rdi]
    cmp  dl, byte ptr [rsi]
    jne  .L135
    test dl, dl
    je   .L134
    inc  rdi
    inc  rsi
    jmp  .L133
.L134:
    mov  eax, 1
.L135:
    ret

.L136:
    xor  eax, eax
    mov  r10, rdi
.L137:
    movzx edx, byte ptr [rdi]
    test edx, edx
    jz   .L138
    sub  edx, '0'
    cmp  edx, 9
    ja   .L139
    imul eax, eax, 10
    add  eax, edx
    inc  rdi
    jmp  .L137
.L138:
    cmp  rdi, r10
    je   .L139
    ret
.L139:
    mov  eax, -1
    ret

.L140:
    sub  rsp, 8
    cmp  dword ptr [rip + .L54], 0
    jne  .L141

    mov  eax, SYS_open
    mov  rdi, qword ptr [rip + .L44]
    xor  esi, esi
    xor  edx, edx
    syscall
    test rax, rax
    js   .L142
    mov  rbx, rax
    mov  eax, SYS_fstat
    mov  rdi, rbx
    lea  rsi, [rip + .L40]
    syscall
    test rax, rax
    js   .L143
    mov  rsi, qword ptr [rip + .L40 + 48]
    test rsi, rsi
    jz   .L143
    mov  eax, SYS_mmap
    xor  edi, edi
    mov  rdx, PROT_READ
    mov  r10, MAP_PRIVATE
    mov  r8, rbx
    xor  r9d, r9d
    syscall
    cmp  rax, -4096
    ja   .L143
    mov  qword ptr [rip + .L63], rax
    mov  qword ptr [rip + .L64], rsi
    mov  eax, SYS_close
    mov  rdi, rbx
    syscall

    lea  rdi, [rip + .L66]
    mov  rsi, qword ptr [rip + .L47]
    mov  edx, SND_STREAM_PLAYBACK
    xor  ecx, ecx
    call snd_pcm_open@PLT
    test eax, eax
    js   .L144

    lea  rdi, [rip + .L67]
    call snd_pcm_hw_params_malloc@PLT
    test eax, eax
    js   .L144
    mov  rdi, qword ptr [rip + .L66]
    mov  rsi, qword ptr [rip + .L67]
    call snd_pcm_hw_params_any@PLT
    test eax, eax
    js   .L144
    mov  rdi, qword ptr [rip + .L66]
    mov  rsi, qword ptr [rip + .L67]
    mov  edx, SND_ACCESS_RW_INTERLEAVED
    call snd_pcm_hw_params_set_access@PLT
    mov  rdi, qword ptr [rip + .L66]
    mov  rsi, qword ptr [rip + .L67]
    mov  edx, SND_FORMAT_S16_LE
    call snd_pcm_hw_params_set_format@PLT
    mov  rdi, qword ptr [rip + .L66]
    mov  rsi, qword ptr [rip + .L67]
    mov  edx, 1
    call snd_pcm_hw_params_set_channels@PLT
    mov  dword ptr [rip + .L70], 24000
    mov  rdi, qword ptr [rip + .L66]
    mov  rsi, qword ptr [rip + .L67]
    lea  rdx, [rip + .L70]
    xor  ecx, ecx
    call snd_pcm_hw_params_set_rate_near@PLT
    mov  rdi, qword ptr [rip + .L66]
    mov  rsi, qword ptr [rip + .L67]
    call snd_pcm_hw_params@PLT
    test eax, eax
    js   .L144
    mov  rdi, qword ptr [rip + .L67]
    call snd_pcm_hw_params_free@PLT
    mov  rdi, qword ptr [rip + .L66]
    call snd_pcm_prepare@PLT
    test eax, eax
    js   .L144
    mov  dword ptr [rip + .L55], 1

    mov  ecx, dword ptr [rip + .L48]
    test ecx, ecx
    jz   .L141
    mov  eax, 24000
    xor  edx, edx
    div  ecx
    mov  ecx, dword ptr [rip + .L49]
    imul ecx, eax
    shl  ecx, 1
    mov  qword ptr [rip + .L65], rcx
.L141:
    add  rsp, 8
    ret

.L142:
    cmp  dword ptr [rip + .L45], 0
    jne  .L96
    lea  rsi, [rip + .L15]
    mov  edx, s_nopcm_len
    call .L131
    add  rsp, 8
    ret
.L143:
    mov  eax, SYS_close
    mov  rdi, rbx
    syscall
    jmp  .L142
.L144:
    cmp  dword ptr [rip + .L71], 0
    jne  .L97
    lea  rsi, [rip + .L16]
    mov  edx, s_alsafail_len
    call .L131
    mov  rdi, qword ptr [rip + .L66]
    test rdi, rdi
    jz   .L141
    call snd_pcm_close@PLT
    mov  qword ptr [rip + .L66], 0
    add  rsp, 8
    ret

.L145:
    sub  rsp, 8
    cmp  dword ptr [rip + .L55], 0
    je   .L150
    mov  ecx, dword ptr [rip + .L48]
    test ecx, ecx
    jz   .L150
    mov  eax, 24000
    xor  edx, edx
    div  ecx
    mov  r12d, eax
.L146:
    test r12d, r12d
    jz   .L150
    mov  rsi, qword ptr [rip + .L63]
    add  rsi, qword ptr [rip + .L65]
    mov  rdi, qword ptr [rip + .L66]
    mov  edx, r12d
    call snd_pcm_writei@PLT
    test eax, eax
    js   .L147
    mov  ecx, eax
    shl  ecx, 1
    add  qword ptr [rip + .L65], rcx
    mov  rcx, qword ptr [rip + .L65]
    cmp  rcx, qword ptr [rip + .L64]
    jae  .L149
    sub  r12d, eax
    jmp  .L146
.L147:
    cmp  eax, -32
    jne  .L148
    mov  rdi, qword ptr [rip + .L66]
    call snd_pcm_prepare@PLT
    jmp  .L146
.L148:
    mov  dword ptr [rip + .L55], 0
    add  rsp, 8
    ret
.L149:
    mov  dword ptr [rip + .L55], 0
.L150:
    add  rsp, 8
    ret

.L151:
    sub  rsp, 8
    cmp  dword ptr [rip + .L55], 0
    je   .L152
    mov  rdi, qword ptr [rip + .L66]
    call snd_pcm_drain@PLT
    mov  rdi, qword ptr [rip + .L66]
    call snd_pcm_close@PLT
    mov  dword ptr [rip + .L55], 0
.L152:
    add  rsp, 8
    ret
