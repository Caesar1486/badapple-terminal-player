.intel_syntax noprefix
.globl _start

.section .text
.L0: .asciz "data\\frames.bin"
.L1:  .asciz "BADAPPLE_FILE"
.L2:   .asciz "BADAPPLE_FPS"
.L3: .asciz "BADAPPLE_START"
.L4: .asciz "BADAPPLE_LIMIT"
.L5: .asciz "BADAPPLE_PLAIN"
.L6:   .asciz "BADAPPLE_PCM"
.L7:   .asciz "assets\\audio.pcm"

.L9: .byte ' ','.',':','-','=','+','*',35
.L10: .byte 27,'[','3','8',';','2',';',0
.L11: .byte 27,'[','2','J',27,'[','H'
s_clear_len = . - .L11
.L12: .byte 27,'[','0','m',10
s_restore_len = . - .L12
.L212: .byte 27,'[','3','2',';','1','H'
s_pos_len = . - .L212

.L14:   .word 0,180,380,580,750,880,1000
.L15: .byte 59,10,10, 122,31,31, 181,70,46, 217,130,74
         .byte 232,176,106, 242,217,168, 251,243,226

.section .text
.L16: .ascii "打不开帧数据文件\n"
s_err_open_len = . - .L16
.L17:  .ascii "帧数据格式不对（需要 BADP v2）\n"
s_err_fmt_len = . - .L17
.L18: .ascii "帧文件长度不符：期望 "
s_err_size_pre_len = . - .L18
.L19: .ascii "，实际 "
s_err_size_mid_len = . - .L19
.L20: .ascii "\n"
s_err_nl_len = . - .L20
.L21: .ascii "fps 只能是 30、60 或 0\n"
s_err_fps_len = . - .L21
.L22: .ascii "起始帧超出总帧数："
s_err_start_pre_len = . - .L22
.L23: .ascii "，共 "
s_err_start_mid_len = . - .L23
.L24: .ascii " 帧\n"
s_err_start_post_len = . - .L24
.L25: .ascii "分辨率超出输出缓冲上限（宽×高×20 > 262144）\n"
s_err_buf_len = . - .L25
.L26: .ascii "参数值必须是非负十进制整数\n"
s_err_num_len = . - .L26
.L27: .ascii "打不开 PCM 文件\n"
s_err_pcm_len = . - .L27

.L28: .ascii "Bad Apple!! terminal player\n"
s_title_len = . - .L28
.L29:  .ascii "> "
.L30: .ascii "  "
.L31: .ascii "1) 30 fps\n"
s_o1_len = . - .L31
.L32: .ascii "2) 60 fps\n"
s_o2_len = . - .L32
.L33: .ascii "3) quit\n"
s_o3_len = . - .L33

.section .bss
.align 64
.L34:     .skip 262144
.L35:    .skip 512
.L36:     .skip 64
.L37:        .skip 768
.L38:    .skip 64
.L39:       .skip 4
.L40:    .skip 8
.L41:    .skip 16
.L42:       .skip 8
.L43:        .skip 8
.L44:         .skip 8
.L45:   .skip 8

.L46:      .skip 4
.L47:      .skip 4
.L48:  .skip 4
.L49:    .skip 4
.L50:    .skip 4
.L51:  .skip 4
.L52:  .skip 4
.L53:    .skip 4
.L54:    .skip 4
.L55:  .skip 4
.L56:   .skip 8
.balign 8
.L57:   .skip 8
.L58: .skip 8
.L59:   .skip 64
.L60:     .skip 8
.L61:    .skip 8
.L62:     .skip 8
.L63: .skip 8
.L64:  .skip 8
.L65:      .skip 8
.L66: .skip 4
.L67:      .skip 24
.L68:     .skip 64

.L69: .skip 8
.L70: .skip 8
.L71: .skip 4
.L72: .skip 4
.L73: .skip 4
.L74: .skip 4
.L75: .skip 4
.L76: .skip 4
.L77: .skip 4
.L78: .skip 4
.L207: .skip 4

.section .text
_start:
    and  rsp, -16
    sub  rsp, 32

    mov  ecx, -11
    call qword ptr [rip + __imp_GetStdHandle]
    mov  qword ptr [rip + .L60], rax

    # 机房场景的控制台适配：输出转 UTF-8、窗口撑到 80x32，让 30 行画面不滚动。
    # 每一步都允许失败——重定向到文件或管道时没有控制台，这里必须静默放过。
    mov  ecx, 65001
    call qword ptr [rip + __imp_SetConsoleOutputCP]

    sub  rsp, 48
    mov  word ptr [rsp + 32], 0
    mov  word ptr [rsp + 34], 0
    mov  word ptr [rsp + 36], 0
    mov  word ptr [rsp + 38], 0
    mov  rcx, qword ptr [rip + .L60]
    mov  edx, 1
    lea  r8, [rsp + 32]
    call qword ptr [rip + __imp_SetConsoleWindowInfo]

    mov  rcx, qword ptr [rip + .L60]
    mov  edx, 0x00200050
    call qword ptr [rip + __imp_SetConsoleScreenBufferSize]

    mov  word ptr [rsp + 32], 0
    mov  word ptr [rsp + 34], 0
    mov  word ptr [rsp + 36], 79
    mov  word ptr [rsp + 38], 31
    mov  rcx, qword ptr [rip + .L60]
    mov  edx, 1
    lea  r8, [rsp + 32]
    call qword ptr [rip + __imp_SetConsoleWindowInfo]
    add  rsp, 48

    mov  rcx, rax
    lea  rdx, [rip + .L39]
    call qword ptr [rip + __imp_GetConsoleMode]
    test eax, eax
    jz   1f
    mov  edx, dword ptr [rip + .L39]
    or   edx, 4
    mov  rcx, qword ptr [rip + .L60]
    call qword ptr [rip + __imp_SetConsoleMode]
1:

    lea  rax, [rip + .L0]
    mov  qword ptr [rip + .L35], rax
    mov  dword ptr [rip + .L50], 30
    mov  dword ptr [rip + .L51], 0
    mov  dword ptr [rip + .L52], 0x7fffffff

    lea  rcx, [rip + .L1]
    lea  rdx, [rip + .L35 + 8]
    mov  r8d, 500
    call qword ptr [rip + __imp_GetEnvironmentVariableA]
    test eax, eax
    jz   2f
    lea  rax, [rip + .L35 + 8]
    mov  qword ptr [rip + .L35], rax
    mov  dword ptr [rip + .L77], 1
2:  lea  rcx, [rip + .L2]
    lea  rdx, [rip + .L36]
    mov  r8d, 60
    call qword ptr [rip + __imp_GetEnvironmentVariableA]
    test eax, eax
    jz   3f
    lea  rdi, [rip + .L36]
    call .L119
    cmp  eax, -1
    je   .L89
    mov  dword ptr [rip + .L50], eax
    mov  dword ptr [rip + .L76], 1
3:  lea  rcx, [rip + .L3]
    lea  rdx, [rip + .L36]
    mov  r8d, 60
    call qword ptr [rip + __imp_GetEnvironmentVariableA]
    test eax, eax
    jz   4f
    lea  rdi, [rip + .L36]
    call .L119
    cmp  eax, -1
    je   .L89
    mov  dword ptr [rip + .L51], eax
4:  lea  rcx, [rip + .L4]
    lea  rdx, [rip + .L36]
    mov  r8d, 60
    call qword ptr [rip + __imp_GetEnvironmentVariableA]
    test eax, eax
    jz   5f
    lea  rdi, [rip + .L36]
    call .L119
    cmp  eax, -1
    je   .L89
    mov  dword ptr [rip + .L52], eax
5:  lea  rcx, [rip + .L5]
    lea  rdx, [rip + .L36]
    mov  r8d, 60
    call qword ptr [rip + __imp_GetEnvironmentVariableA]
    test eax, eax
    jz   6f
    cmp  byte ptr [rip + .L36], '1'
    jne  6f
    mov  dword ptr [rip + .L55], 1
6:  cmp  dword ptr [rip + .L76], 0
    je   65f
    mov  eax, dword ptr [rip + .L50]
    test eax, eax
    jz   65f
    cmp  eax, 30
    je   65f
    cmp  eax, 60
    je   65f
    jmp  .L86
65:

7:
    cmp  dword ptr [rip + .L77], 0
    jne  8f
8:

    mov  rcx, qword ptr [rip + .L35]
    mov  edx, 0x80000000
    mov  r8d, 1
    xor  r9d, r9d
    mov  qword ptr [rsp + 32], 3
    mov  qword ptr [rsp + 40], 0x80
    mov  qword ptr [rsp + 48], 0
    call qword ptr [rip + __imp_CreateFileA]
    cmp  rax, -1
    je   .L83
    mov  qword ptr [rip + .L61], rax

    mov  rcx, rax
    lea  rdx, [rip + .L41]
    call qword ptr [rip + __imp_GetFileSizeEx]
    mov  rsi, qword ptr [rip + .L41]
    mov  qword ptr [rip + .L57], rsi

    xor  ecx, ecx
    mov  rdx, rsi
    mov  r8d, 0x3000
    mov  r9d, 4
    call qword ptr [rip + __imp_VirtualAlloc]
    test rax, rax
    jz   .L82
    mov  qword ptr [rip + .L56], rax

    mov  rcx, qword ptr [rip + .L61]
    mov  rdx, rax
    mov  r8d, esi
    lea  r9, [rip + .L40]
    mov  qword ptr [rsp + 32], 0
    call qword ptr [rip + __imp_ReadFile]

    mov  rbx, qword ptr [rip + .L56]

    cmp  dword ptr [rbx], 0x50444142
    jne  .L84
    cmp  word ptr [rbx + 4], 2
    jne  .L84
    movzx eax, word ptr [rbx + 6]
    mov  dword ptr [rip + .L46], eax
    movzx eax, word ptr [rbx + 8]
    mov  dword ptr [rip + .L47], eax
    mov  eax, dword ptr [rbx + 10]
    mov  dword ptr [rip + .L48], eax
    mov  ecx, dword ptr [rip + .L46]
    imul ecx, dword ptr [rip + .L47]
    mov  dword ptr [rip + .L49], ecx

    mov  eax, dword ptr [rip + .L48]
    cmp  dword ptr [rip + .L50], 60
    jne  .L208
    shl  eax, 1
.L208:
    mov  dword ptr [rip + .L207], eax

    cmp  dword ptr [rip + .L46], 0
    je   .L84
    cmp  dword ptr [rip + .L47], 0
    je   .L84
    cmp  dword ptr [rip + .L48], 0
    je   .L84

    mov  eax, dword ptr [rip + .L49]
    mov  ecx, eax
    mov  eax, dword ptr [rip + .L48]
    imul rcx, rax
    add  rcx, 14
    mov  qword ptr [rip + .L58], rcx
    cmp  rcx, qword ptr [rip + .L57]
    jne  .L85

    mov  eax, dword ptr [rip + .L49]
    mov  rcx, rax
    imul rcx, rcx, 20
    cmp  rcx, 262144
    ja   .L88

    call .L103

    mov  eax, dword ptr [rip + .L51]
    cmp  eax, dword ptr [rip + .L207]
    jb   7f
    jmp  .L87
7:  mov  dword ptr [rip + .L51], eax
    mov  dword ptr [rip + .L54], eax
    add  eax, dword ptr [rip + .L52]
    mov  ecx, dword ptr [rip + .L207]
    cmp  eax, ecx
    jb   8f
    mov  eax, ecx
8:  mov  dword ptr [rip + .L53], eax

    call .L123

    lea  rcx, [rip + .L42]
    call qword ptr [rip + __imp_QueryPerformanceFrequency]

    mov  eax, dword ptr [rip + .L50]
    test eax, eax
    jz   9f
    mov  rax, qword ptr [rip + .L42]
    xor  edx, edx
    mov  ecx, dword ptr [rip + .L50]
    div  rcx
    mov  qword ptr [rip + .L45], rax
    lea  rcx, [rip + .L43]
    call qword ptr [rip + __imp_QueryPerformanceCounter]
    mov  rax, qword ptr [rip + .L43]
    mov  qword ptr [rip + .L44], rax
9:

    cmp  dword ptr [rip + .L55], 0
    jne  10f
    mov  rcx, qword ptr [rip + .L60]
    mov  rcx, qword ptr [rip + .L60]
    lea  rdx, [rip + .L11]
    mov  r8d, s_clear_len
    lea  r9, [rip + .L40]
    mov  qword ptr [rsp + 32], 0
    call qword ptr [rip + __imp_WriteFile]
10:
.L79:
    mov  eax, dword ptr [rip + .L54]
    cmp  eax, dword ptr [rip + .L53]
    jae  .L81

    cmp  dword ptr [rip + .L50], 60
    jne  .L209
    shr  eax, 1
.L209:
    mov  ecx, dword ptr [rip + .L49]
    imul rax, rcx
    mov  rbx, qword ptr [rip + .L56]
    lea  rbx, [rbx + rax + 14]

    call .L94

    mov  rcx, qword ptr [rip + .L60]
    lea  rdx, [rip + .L34]
    mov  r8, r12
    sub  r8, rdx
    lea  r9, [rip + .L40]
    mov  qword ptr [rsp + 32], 0
    call qword ptr [rip + __imp_WriteFile]

    cmp  dword ptr [rip + .L55], 0
    jne  .L211
    mov  rcx, qword ptr [rip + .L60]
    lea  rdx, [rip + .L212]
    mov  r8d, s_pos_len
    lea  r9, [rip + .L40]
    mov  qword ptr [rsp + 32], 0
    call qword ptr [rip + __imp_WriteFile]
.L211:

    cmp  dword ptr [rip + .L50], 0
    je   .L80
    lea  rcx, [rip + .L43]
    call qword ptr [rip + __imp_QueryPerformanceCounter]
    mov  rax, qword ptr [rip + .L43]
    sub  rax, qword ptr [rip + .L44]

    mov  ecx, dword ptr [rip + .L54]
    sub  ecx, dword ptr [rip + .L51]
    inc  ecx
    mov  rdx, qword ptr [rip + .L45]
    imul rdx, rcx
    sub  rdx, rax
    jle  .L80

    imul rdx, rdx, 1000
    mov  rax, rdx
    xor  edx, edx
    div  qword ptr [rip + .L42]
    test eax, eax
    jz   .L80
    mov  ecx, eax
    call qword ptr [rip + __imp_Sleep]
.L80:
    inc  dword ptr [rip + .L54]
    jmp  .L79

.L81:
    cmp  dword ptr [rip + .L55], 0
    jne  .L82
    mov  rcx, qword ptr [rip + .L60]
    lea  rdx, [rip + .L12]
    mov  r8d, s_restore_len
    lea  r9, [rip + .L40]
    mov  qword ptr [rsp + 32], 0
    call qword ptr [rip + __imp_WriteFile]
.L82:
    xor  ecx, ecx
    call qword ptr [rip + __imp_ExitProcess]

.L83:
    lea  rcx, [rip + .L16]
    mov  edx, s_err_open_len
    call .L92
    jmp  .L91
.L84:
    lea  rcx, [rip + .L17]
    mov  edx, s_err_fmt_len
    call .L92
    jmp  .L91
.L85:
    lea  rcx, [rip + .L18]
    mov  edx, s_err_size_pre_len
    call .L92
    mov  rcx, qword ptr [rip + .L58]
    call .L93
    lea  rcx, [rip + .L19]
    mov  edx, s_err_size_mid_len
    call .L92
    mov  rcx, qword ptr [rip + .L57]
    call .L93
    lea  rcx, [rip + .L20]
    mov  edx, s_err_nl_len
    call .L92
    jmp  .L91
.L86:
    lea  rcx, [rip + .L21]
    mov  edx, s_err_fps_len
    call .L92
    jmp  .L91
.L87:
    lea  rcx, [rip + .L22]
    mov  edx, s_err_start_pre_len
    call .L92
    mov  ecx, dword ptr [rip + .L51]
    call .L93
    lea  rcx, [rip + .L23]
    mov  edx, s_err_start_mid_len
    call .L92
    mov  ecx, dword ptr [rip + .L48]
    call .L93
    lea  rcx, [rip + .L24]
    mov  edx, s_err_start_post_len
    call .L92
    jmp  .L91
.L88:
    lea  rcx, [rip + .L25]
    mov  edx, s_err_buf_len
    call .L92
    jmp  .L91
.L89:
    lea  rcx, [rip + .L26]
    mov  edx, s_err_num_len
    call .L92
    jmp  .L91
.L90:
    lea  rcx, [rip + .L27]
    mov  edx, s_err_pcm_len
    call .L92
.L91:
    mov  ecx, 1
    call qword ptr [rip + __imp_ExitProcess]

.L92:
    push rbp
    mov  rbp, rsp
    sub  rsp, 0x60
    mov  qword ptr [rbp - 8], rcx
    mov  qword ptr [rbp - 16], rdx
    mov  ecx, -12
    call qword ptr [rip + __imp_GetStdHandle]
    mov  rcx, rax
    mov  rdx, qword ptr [rbp - 8]
    mov  r8, qword ptr [rbp - 16]
    lea  r9, [rbp - 40]
    mov  qword ptr [rsp + 0x20], 0
    call qword ptr [rip + __imp_WriteFile]
    leave
    ret

.L93:
    push rbp
    mov  rbp, rsp
    sub  rsp, 0x40
    lea  r8, [rip + .L59 + 48]
    mov  rax, rcx
    mov  r9, 10
1:  xor  edx, edx
    div  r9
    add  dl, '0'
    dec  r8
    mov  byte ptr [r8], dl
    test rax, rax
    jnz  1b
    lea  rax, [rip + .L59 + 48]
    mov  rdx, rax
    sub  rdx, r8
    mov  rcx, r8
    call .L92
    leave
    ret

.L94:
    lea  r12, [rip + .L34]
    mov  r13d, -1
    xor  r14d, r14d
.L95:
    cmp  r14d, dword ptr [rip + .L47]
    jae  .L102
    cmp  dword ptr [rip + .L55], 0
    jne  .L99

    mov  byte ptr [r12], 27
    mov  byte ptr [r12 + 1], '['
    add  r12, 2
    lea  eax, [r14 + 1]
    call .L114
    mov  byte ptr [r12], ';'
    mov  byte ptr [r12 + 1], '1'
    mov  byte ptr [r12 + 2], 'H'
    add  r12, 3

    xor  r15d, r15d
.L96:
    cmp  r15d, dword ptr [rip + .L46]
    jae  .L98
    movzx eax, byte ptr [rbx]
    inc  rbx
    cmp  eax, r13d
    je   .L97
    mov  r13d, eax
    mov  rcx, qword ptr [rip + .L10]
    mov  qword ptr [r12], rcx
    add  r12, 7
    lea  rcx, [rip + .L37]
    lea  rdx, [rax + rax*2]
    add  rcx, rdx
    movzx eax, byte ptr [rcx]
    call .L114
    mov  byte ptr [r12], ';'
    inc  r12
    lea  rcx, [rip + .L37]
    mov  eax, r13d
    lea  rdx, [rax + rax*2]
    add  rcx, rdx
    movzx eax, byte ptr [rcx + 1]
    call .L114
    mov  byte ptr [r12], ';'
    inc  r12
    lea  rcx, [rip + .L37]
    mov  eax, r13d
    lea  rdx, [rax + rax*2]
    add  rcx, rdx
    movzx eax, byte ptr [rcx + 2]
    call .L114
    mov  byte ptr [r12], 'm'
    inc  r12
    mov  eax, r13d
.L97:
    shr  eax, 5
    lea  rcx, [rip + .L9]
    mov  al, byte ptr [rcx + rax]
    mov  byte ptr [r12], al
    inc  r12
    inc  r15d
    jmp  .L96
.L98:
    inc  r14d
    jmp  .L95

.L99:
    xor  r15d, r15d
.L100:
    cmp  r15d, dword ptr [rip + .L46]
    jae  .L101
    movzx eax, byte ptr [rbx]
    inc  rbx
    shr  eax, 5
    lea  rcx, [rip + .L9]
    mov  al, byte ptr [rcx + rax]
    mov  byte ptr [r12], al
    inc  r12
    inc  r15d
    jmp  .L100
.L101:
    mov  byte ptr [r12], 10
    inc  r12
    inc  r14d
    jmp  .L95
.L102:
    ret

.L103:
    xor  r8d, r8d
.L104:
    cmp  r8d, 256
    jae  .L113
    mov  eax, r8d
    imul eax, eax, 1000
    xor  edx, edx
    mov  ecx, 255
    div  ecx
    mov  r9d, eax
    xor  r10d, r10d
.L105:
    lea  eax, [r10 + 1]
    cmp  eax, 7
    jae  .L106
    lea  rcx, [rip + .L14]
    movzx edx, word ptr [rcx + rax*2]
    cmp  edx, r9d
    jae  .L107
    inc  r10d
    jmp  .L105
.L106:
    mov  r10d, 5
.L107:
    lea  rcx, [rip + .L14]
    movzx esi, word ptr [rcx + r10*2]
    movzx edi, word ptr [rcx + r10*2 + 2]
    mov  r11d, edi
    sub  r11d, esi
    mov  ecx, r9d
    sub  ecx, esi
    mov  eax, 4096
    test r11d, r11d
    jz   .L108
    imul ecx, ecx, 4096
    mov  eax, ecx
    xor  edx, edx
    div  r11d
.L108:
    mov  r11d, eax
    xor  esi, esi
.L109:
    cmp  esi, 3
    jae  .L112
    lea  rcx, [rip + .L15]
    lea  edi, [r10 + r10*2]
    add  edi, esi
    movzx eax, byte ptr [rcx + rdi]
    movzx edx, byte ptr [rcx + rdi + 3]
    sub  edx, eax
    imul edx, r11d
    sar  edx, 12
    add  eax, edx
    test eax, eax
    jns  .L110
    xor  eax, eax
.L110:
    cmp  eax, 255
    jle  .L111
    mov  eax, 255
.L111:
    lea  rcx, [rip + .L37]
    lea  edi, [r8 + r8*2]
    add  edi, esi
    mov  byte ptr [rcx + rdi], al
    inc  esi
    jmp  .L109
.L112:
    inc  r8d
    jmp  .L104
.L113:
    ret

.L114:
    lea  r10, [rip + .L38 + 8]
    mov  ecx, 10
    test eax, eax
    jnz  .L115
    dec  r10
    mov  byte ptr [r10], '0'
    jmp  .L116
.L115:
    xor  edx, edx
    div  ecx
    add  dl, '0'
    dec  r10
    mov  byte ptr [r10], dl
    test eax, eax
    jnz  .L115
.L116:
    lea  r11, [rip + .L38 + 8]
.L117:
    cmp  r10, r11
    jae  .L118
    mov  al, byte ptr [r10]
    mov  byte ptr [r12], al
    inc  r12
    inc  r10
    jmp  .L117
.L118:
    ret

.L119:
    xor  eax, eax
    mov  r9, rdi
.L120:
    movzx edx, byte ptr [rdi]
    test edx, edx
    jz   .L121
    sub  edx, '0'
    cmp  edx, 9
    ja   .L122
    imul eax, eax, 10
    add  eax, edx
    inc  rdi
    jmp  .L120
.L121:
    cmp  rdi, r9
    je   .L122
    ret
.L122:
    mov  eax, -1
    ret

.L123:
    cmp  dword ptr [rip + .L50], 0
    je   .L129
    sub  rsp, 8
    push rbx
    push r12
    sub  rsp, 64

    lea  rcx, [rip + .L6]
    lea  rdx, [rip + .L35 + 260]
    mov  r8d, 240
    call qword ptr [rip + __imp_GetEnvironmentVariableA]
    test eax, eax
    jz   .L124
    mov  dword ptr [rip + .L78], 1
    lea  rax, [rip + .L35 + 260]
    jmp  .L125
.L124:
    lea  rax, [rip + .L7]
.L125:
    mov  rcx, rax
    mov  edx, 0x80000000
    mov  r8d, 1
    xor  r9d, r9d
    mov  qword ptr [rsp + 32], 3
    mov  qword ptr [rsp + 40], 0x80
    mov  qword ptr [rsp + 48], 0
    call qword ptr [rip + __imp_CreateFileA]
    cmp  rax, -1
    jne  12f
    cmp  dword ptr [rip + .L78], 0
    jne  .L90
    jmp  .L128
12: mov  qword ptr [rip + .L62], rax

    mov  rcx, rax
    lea  rdx, [rip + .L64]
    call qword ptr [rip + __imp_GetFileSizeEx]
    test eax, eax
    jz   .L127

    mov  rdx, qword ptr [rip + .L64]
    xor  ecx, ecx
    mov  r8d, 0x3000
    mov  r9d, 4
    call qword ptr [rip + __imp_VirtualAlloc]
    test rax, rax
    jz   .L127
    mov  qword ptr [rip + .L63], rax

    mov  rcx, qword ptr [rip + .L62]
    mov  rdx, rax
    mov  r8, qword ptr [rip + .L64]
    lea  r9, [rip + .L40]
    mov  qword ptr [rsp + 32], 0
    call qword ptr [rip + __imp_ReadFile]

    mov  eax, dword ptr [rip + .L51]
    test eax, eax
    jz   .L126
    mov  eax, 24000
    xor  edx, edx
    div  dword ptr [rip + .L50]
    imul eax, dword ptr [rip + .L51]
    shl  rax, 1
    add  qword ptr [rip + .L63], rax
    sub  qword ptr [rip + .L64], rax

.L126:
    lea  rdi, [rip + .L67]
    xor  eax, eax
    mov  ecx, 3
    rep  stosq
    mov  word ptr [rip + .L67], 1
    mov  word ptr [rip + .L67 + 2], 1
    mov  dword ptr [rip + .L67 + 4], 24000
    mov  dword ptr [rip + .L67 + 8], 48000
    mov  word ptr [rip + .L67 + 12], 2
    mov  word ptr [rip + .L67 + 14], 16
    mov  word ptr [rip + .L67 + 16], 0

    lea  rcx, [rip + .L65]
    mov  edx, -1
    lea  r8, [rip + .L67]
    xor  r9d, r9d
    mov  qword ptr [rsp + 32], 0
    mov  qword ptr [rsp + 40], 0
    call qword ptr [rip + __imp_waveOutOpen]
    test eax, eax
    jnz  .L127

    lea  rdi, [rip + .L68]
    xor  eax, eax
    mov  ecx, 6
    rep  stosq
    mov  rax, qword ptr [rip + .L63]
    mov  qword ptr [rip + .L68], rax
    mov  rax, qword ptr [rip + .L64]
    cmp  rax, 0x7ffff0
    jbe  11f
    mov  eax, 0x7ffff0
11: mov  dword ptr [rip + .L68 + 8], eax

    mov  rcx, qword ptr [rip + .L65]
    lea  rdx, [rip + .L68]
    mov  r8d, 48
    call qword ptr [rip + __imp_waveOutPrepareHeader]
    mov  rcx, qword ptr [rip + .L65]
    lea  rdx, [rip + .L68]
    mov  r8d, 48
    call qword ptr [rip + __imp_waveOutWrite]
    mov  dword ptr [rip + .L66], 1
    jmp  .L128
.L127:
    mov  rcx, qword ptr [rip + .L62]
    call qword ptr [rip + __imp_CloseHandle]
.L128:
    add  rsp, 64
    pop  r12
    pop  rbx
    add  rsp, 8
.L129:
    ret

.L130:
    sub  rsp, 40
    mov  rcx, qword ptr [rip + .L60]
    lea  r9, [rip + .L71]
    mov  qword ptr [rsp + 32], 0
    call qword ptr [rip + __imp_WriteFile]
    add  rsp, 40
    ret

.L131:
    sub  rsp, 40

    mov  ecx, -10
    call qword ptr [rip + __imp_GetStdHandle]
    mov  qword ptr [rip + .L69], rax
    mov  rcx, rax
    lea  rdx, [rip + .L73]
    call qword ptr [rip + __imp_GetConsoleMode]
    test eax, eax
    jz   1f
    mov  eax, dword ptr [rip + .L73]
    mov  dword ptr [rip + .L74], eax
    and  eax, -7
    or   eax, 0x200
    mov  edx, eax
    mov  rcx, qword ptr [rip + .L69]
    call qword ptr [rip + __imp_SetConsoleMode]
    mov  dword ptr [rip + .L75], 1
1:
    mov  dword ptr [rip + .L72], 0

.L132:
    lea  rdx, [rip + .L11]
    mov  r8d, s_clear_len
    call .L143
    lea  rdx, [rip + .L28]
    mov  r8d, s_title_len
    call .L143

    cmp  dword ptr [rip + .L72], 0
    jne  2f
    lea  rdx, [rip + .L29]
    jmp  3f
2:  lea  rdx, [rip + .L30]
3:  mov  r8d, 2
    call .L143
    lea  rdx, [rip + .L31]
    mov  r8d, s_o1_len
    call .L143

    cmp  dword ptr [rip + .L72], 1
    jne  4f
    lea  rdx, [rip + .L29]
    jmp  5f
4:  lea  rdx, [rip + .L30]
5:  mov  r8d, 2
    call .L143
    lea  rdx, [rip + .L32]
    mov  r8d, s_o2_len
    call .L143

    cmp  dword ptr [rip + .L72], 2
    jne  6f
    lea  rdx, [rip + .L29]
    jmp  7f
6:  lea  rdx, [rip + .L30]
7:  mov  r8d, 2
    call .L143
    lea  rdx, [rip + .L33]
    mov  r8d, s_o3_len
    call .L143

.L133:
    lea  rdx, [rip + .L70]
    call .L144
    test eax, eax
    jz   .L140
    cmp  dword ptr [rip + .L71], 1
    jb   .L140
    mov  al, byte ptr [rip + .L70]
    cmp  al, 27
    je   .L134
    cmp  al, 13
    je   .L137
    cmp  al, 10
    je   .L137
    cmp  al, '1'
    je   .L138
    cmp  al, '2'
    je   .L139
    cmp  al, '3'
    je   .L140
    cmp  al, 'q'
    je   .L140
    jmp  .L133

.L134:
    lea  rdx, [rip + .L70 + 1]
    call .L144
    test eax, eax
    jz   .L140
    cmp  dword ptr [rip + .L71], 1
    jb   .L140
    cmp  byte ptr [rip + .L70 + 1], '['
    jne  .L133
    lea  rdx, [rip + .L70 + 2]
    call .L144
    test eax, eax
    jz   .L140
    cmp  dword ptr [rip + .L71], 1
    jb   .L140
    mov  al, byte ptr [rip + .L70 + 2]
    cmp  al, 'A'
    je   .L135
    cmp  al, 'B'
    je   .L136
    jmp  .L133

.L135:
    dec  dword ptr [rip + .L72]
    jns  .L132
    mov  dword ptr [rip + .L72], 2
    jmp  .L132

.L136:
    inc  dword ptr [rip + .L72]
    cmp  dword ptr [rip + .L72], 3
    jb   .L132
    mov  dword ptr [rip + .L72], 0
    jmp  .L132

.L137:
    mov  eax, dword ptr [rip + .L72]
    test eax, eax
    jz   .L138
    cmp  eax, 1
    je   .L139
    jmp  .L140

.L138:
    mov  dword ptr [rip + .L50], 30
    jmp  .L141
.L139:
    mov  dword ptr [rip + .L50], 60
    jmp  .L141

.L140:
    call .L142
    xor  ecx, ecx
    call qword ptr [rip + __imp_ExitProcess]

.L141:
    call .L142
    add  rsp, 40
    ret

.L142:
    cmp  dword ptr [rip + .L75], 0
    je   1f
    mov  rcx, qword ptr [rip + .L69]
    mov  edx, dword ptr [rip + .L74]
    call qword ptr [rip + __imp_SetConsoleMode]
    mov  dword ptr [rip + .L75], 0
1:  ret

.L143:
    sub  rsp, 40
    mov  rcx, qword ptr [rip + .L60]
    lea  r9, [rip + .L71]
    mov  qword ptr [rsp + 32], 0
    call qword ptr [rip + __imp_WriteFile]
    add  rsp, 40
    ret

.L144:
    sub  rsp, 40
    mov  rcx, qword ptr [rip + .L69]
    mov  r8d, 1
    lea  r9, [rip + .L71]
    mov  qword ptr [rsp + 32], 0
    call qword ptr [rip + __imp_ReadFile]
    add  rsp, 40
    ret
