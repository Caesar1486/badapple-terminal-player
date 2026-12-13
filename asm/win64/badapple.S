.intel_syntax noprefix
.globl _start

.section .data
.L0: .asciz "data\\frames.bin"
.L1:  .asciz "BADAPPLE_FILE"
.L2:   .asciz "BADAPPLE_FPS"
.L3: .asciz "BADAPPLE_START"
.L4: .asciz "BADAPPLE_LIMIT"
.L5: .asciz "BADAPPLE_PLAIN"
.L6:   .asciz "BADAPPLE_PCM"
.L7:   .asciz "assets\\audio.pcm"
.L8: .asciz "data\\frames60.bin"

.L9: .byte ' ','.','*',35
.L10: .byte 27,'[','3','8',';','2',';',0
.L11: .byte 27,'[','2','J',27,'[','H'
s_clear_len = . - .L11
.L12: .byte 27,'[','0','m',10
s_restore_len = . - .L12

.L13:   .word 0,180,380,580,750,880,1000
.L14: .byte 59,10,10, 122,31,31, 181,70,46, 217,130,74
         .byte 232,176,106, 242,217,168, 251,243,226

.section .data
.L15: .ascii "打不开帧数据文件\n"
s_err_open_len = . - .L15
.L16:  .ascii "帧数据格式不对（需要 BADP v2）\n"
s_err_fmt_len = . - .L16
.L17: .ascii "帧文件长度不符：期望 "
s_err_size_pre_len = . - .L17
.L18: .ascii "，实际 "
s_err_size_mid_len = . - .L18
.L19: .ascii "\n"
s_err_nl_len = . - .L19
.L20: .ascii "fps 只能是 30、60 或 0\n"
s_err_fps_len = . - .L20
.L21: .ascii "起始帧超出总帧数："
s_err_start_pre_len = . - .L21
.L22: .ascii "，共 "
s_err_start_mid_len = . - .L22
.L23: .ascii " 帧\n"
s_err_start_post_len = . - .L23
.L24: .ascii "分辨率超出输出缓冲上限（宽×高×20 > 262144）\n"
s_err_buf_len = . - .L24

.L25: .ascii "Bad Apple!! terminal player\n"
s_title_len = . - .L25
.L26:  .ascii "> "
.L27: .ascii "  "
.L28: .ascii "1) 30 fps\n"
s_o1_len = . - .L28
.L29: .ascii "2) 60 fps\n"
s_o2_len = . - .L29
.L30: .ascii "3) quit\n"
s_o3_len = . - .L30

.section .bss
.align 64
.L31:     .skip 262144
.L32:    .skip 512
.L33:     .skip 64
.L34:        .skip 768
.L35:    .skip 64
.L36:       .skip 4
.L37:    .skip 8
.L38:    .skip 16
.L39:       .skip 8
.L40:        .skip 8
.L41:         .skip 8
.L42:   .skip 8

.L43:      .skip 4
.L44:      .skip 4
.L45:  .skip 4
.L46:    .skip 4
.L47:    .skip 4
.L48:  .skip 4
.L49:  .skip 4
.L50:    .skip 4
.L51:    .skip 4
.L52:  .skip 4
.L53:   .skip 8
.balign 8
.L54:   .skip 8
.L55: .skip 8
.L56:   .skip 64
.L57:     .skip 8
.L58:    .skip 8
.L59:     .skip 8
.L60: .skip 8
.L61:  .skip 8
.L62:      .skip 8
.L63: .skip 4
.L64:      .skip 24
.L65:     .skip 64

.L66: .skip 8
.L67: .skip 8
.L68: .skip 4
.L69: .skip 4
.L70: .skip 4
.L71: .skip 4
.L72: .skip 4
.L73: .skip 4
.L74: .skip 4

.section .text
_start:
    and  rsp, -16
    sub  rsp, 32

    mov  ecx, -11
    call qword ptr [rip + __imp_GetStdHandle]
    mov  qword ptr [rip + .L57], rax

    mov  rcx, rax
    lea  rdx, [rip + .L36]
    call qword ptr [rip + __imp_GetConsoleMode]
    test eax, eax
    jz   1f
    mov  edx, dword ptr [rip + .L36]
    or   edx, 4
    mov  rcx, qword ptr [rip + .L57]
    call qword ptr [rip + __imp_SetConsoleMode]
1:

    lea  rax, [rip + .L0]
    mov  qword ptr [rip + .L32], rax
    mov  dword ptr [rip + .L47], 30
    mov  dword ptr [rip + .L48], 0
    mov  dword ptr [rip + .L49], 0x7fffffff

    lea  rcx, [rip + .L1]
    lea  rdx, [rip + .L32 + 8]
    mov  r8d, 500
    call qword ptr [rip + __imp_GetEnvironmentVariableA]
    test eax, eax
    jz   2f
    lea  rax, [rip + .L32 + 8]
    mov  qword ptr [rip + .L32], rax
    mov  dword ptr [rip + .L74], 1
2:  lea  rcx, [rip + .L2]
    lea  rdx, [rip + .L33]
    mov  r8d, 60
    call qword ptr [rip + __imp_GetEnvironmentVariableA]
    test eax, eax
    jz   3f
    lea  rdi, [rip + .L33]
    call .L113
    mov  dword ptr [rip + .L47], eax
    mov  dword ptr [rip + .L73], 1
3:  lea  rcx, [rip + .L3]
    lea  rdx, [rip + .L33]
    mov  r8d, 60
    call qword ptr [rip + __imp_GetEnvironmentVariableA]
    test eax, eax
    jz   4f
    lea  rdi, [rip + .L33]
    call .L113
    mov  dword ptr [rip + .L48], eax
4:  lea  rcx, [rip + .L4]
    lea  rdx, [rip + .L33]
    mov  r8d, 60
    call qword ptr [rip + __imp_GetEnvironmentVariableA]
    test eax, eax
    jz   5f
    lea  rdi, [rip + .L33]
    call .L113
    mov  dword ptr [rip + .L49], eax
5:  lea  rcx, [rip + .L5]
    lea  rdx, [rip + .L33]
    mov  r8d, 60
    call qword ptr [rip + __imp_GetEnvironmentVariableA]
    test eax, eax
    jz   6f
    cmp  byte ptr [rip + .L33], '1'
    jne  6f
    mov  dword ptr [rip + .L52], 1
6:  cmp  dword ptr [rip + .L73], 0
    je   65f
    mov  eax, dword ptr [rip + .L47]
    test eax, eax
    jz   65f
    cmp  eax, 30
    je   65f
    cmp  eax, 60
    je   65f
    jmp  .L82
65:

7:
    cmp  dword ptr [rip + .L74], 0
    jne  8f
    cmp  dword ptr [rip + .L47], 60
    jb   8f
    lea  rax, [rip + .L8]
    mov  qword ptr [rip + .L32], rax
8:

    mov  rcx, qword ptr [rip + .L32]
    mov  edx, 0x80000000
    mov  r8d, 1
    xor  r9d, r9d
    mov  qword ptr [rsp + 32], 3
    mov  qword ptr [rsp + 40], 0x80
    mov  qword ptr [rsp + 48], 0
    call qword ptr [rip + __imp_CreateFileA]
    cmp  rax, -1
    je   .L79
    mov  qword ptr [rip + .L58], rax

    mov  rcx, rax
    lea  rdx, [rip + .L38]
    call qword ptr [rip + __imp_GetFileSizeEx]
    mov  rsi, qword ptr [rip + .L38]
    mov  qword ptr [rip + .L54], rsi

    xor  ecx, ecx
    mov  rdx, rsi
    mov  r8d, 0x3000
    mov  r9d, 4
    call qword ptr [rip + __imp_VirtualAlloc]
    test rax, rax
    jz   .L78
    mov  qword ptr [rip + .L53], rax

    mov  rcx, qword ptr [rip + .L58]
    mov  rdx, rax
    mov  r8d, esi
    lea  r9, [rip + .L37]
    mov  qword ptr [rsp + 32], 0
    call qword ptr [rip + __imp_ReadFile]

    mov  rbx, qword ptr [rip + .L53]

    cmp  dword ptr [rbx], 0x50444142
    jne  .L80
    cmp  word ptr [rbx + 4], 2
    jne  .L80
    movzx eax, word ptr [rbx + 6]
    mov  dword ptr [rip + .L43], eax
    movzx eax, word ptr [rbx + 8]
    mov  dword ptr [rip + .L44], eax
    mov  eax, dword ptr [rbx + 10]
    mov  dword ptr [rip + .L45], eax
    mov  ecx, dword ptr [rip + .L43]
    imul ecx, dword ptr [rip + .L44]
    mov  dword ptr [rip + .L46], ecx

    cmp  dword ptr [rip + .L43], 0
    je   .L80
    cmp  dword ptr [rip + .L44], 0
    je   .L80
    cmp  dword ptr [rip + .L45], 0
    je   .L80

    mov  eax, dword ptr [rip + .L46]
    mov  ecx, eax
    mov  eax, dword ptr [rip + .L45]
    imul rcx, rax
    add  rcx, 14
    mov  qword ptr [rip + .L55], rcx
    cmp  rcx, qword ptr [rip + .L54]
    jne  .L81

    mov  eax, dword ptr [rip + .L46]
    mov  rcx, rax
    imul rcx, rcx, 20
    cmp  rcx, 262144
    ja   .L84

    call .L97

    mov  eax, dword ptr [rip + .L48]
    cmp  eax, dword ptr [rip + .L45]
    jb   7f
    jmp  .L83
7:  mov  dword ptr [rip + .L48], eax
    mov  dword ptr [rip + .L51], eax
    add  eax, dword ptr [rip + .L49]
    mov  ecx, dword ptr [rip + .L45]
    cmp  eax, ecx
    jb   8f
    mov  eax, ecx
8:  mov  dword ptr [rip + .L50], eax

    call .L116

    lea  rcx, [rip + .L39]
    call qword ptr [rip + __imp_QueryPerformanceFrequency]

    mov  eax, dword ptr [rip + .L47]
    test eax, eax
    jz   9f
    mov  rax, qword ptr [rip + .L39]
    xor  edx, edx
    mov  ecx, dword ptr [rip + .L47]
    div  rcx
    mov  qword ptr [rip + .L42], rax
    lea  rcx, [rip + .L40]
    call qword ptr [rip + __imp_QueryPerformanceCounter]
    mov  rax, qword ptr [rip + .L40]
    mov  qword ptr [rip + .L41], rax
9:

    cmp  dword ptr [rip + .L52], 0
    jne  10f
    mov  rcx, qword ptr [rip + .L57]
    lea  rdx, [rip + .L11]
    mov  r8d, s_clear_len
    lea  r9, [rip + .L37]
    mov  qword ptr [rsp + 32], 0
    call qword ptr [rip + __imp_WriteFile]
10:
.L75:
    mov  eax, dword ptr [rip + .L51]
    cmp  eax, dword ptr [rip + .L50]
    jae  .L77

    mov  ecx, dword ptr [rip + .L46]
    imul rax, rcx
    mov  rbx, qword ptr [rip + .L53]
    lea  rbx, [rbx + rax + 14]

    call .L88

    mov  rcx, qword ptr [rip + .L57]
    lea  rdx, [rip + .L31]
    mov  r8, r12
    sub  r8, rdx
    lea  r9, [rip + .L37]
    mov  qword ptr [rsp + 32], 0
    call qword ptr [rip + __imp_WriteFile]

    cmp  dword ptr [rip + .L47], 0
    je   .L76
    lea  rcx, [rip + .L40]
    call qword ptr [rip + __imp_QueryPerformanceCounter]
    mov  rax, qword ptr [rip + .L40]
    sub  rax, qword ptr [rip + .L41]

    mov  ecx, dword ptr [rip + .L51]
    sub  ecx, dword ptr [rip + .L48]
    inc  ecx
    mov  rdx, qword ptr [rip + .L42]
    imul rdx, rcx
    sub  rdx, rax
    jle  .L76

    imul rdx, rdx, 1000
    mov  rax, rdx
    xor  edx, edx
    div  qword ptr [rip + .L39]
    test eax, eax
    jz   .L76
    mov  ecx, eax
    call qword ptr [rip + __imp_Sleep]
.L76:
    inc  dword ptr [rip + .L51]
    jmp  .L75

.L77:
    cmp  dword ptr [rip + .L52], 0
    jne  .L78
    mov  rcx, qword ptr [rip + .L57]
    lea  rdx, [rip + .L12]
    mov  r8d, s_restore_len
    lea  r9, [rip + .L37]
    mov  qword ptr [rsp + 32], 0
    call qword ptr [rip + __imp_WriteFile]
.L78:
    xor  ecx, ecx
    call qword ptr [rip + __imp_ExitProcess]

.L79:
    lea  rcx, [rip + .L15]
    mov  edx, s_err_open_len
    call .L86
    jmp  .L85
.L80:
    lea  rcx, [rip + .L16]
    mov  edx, s_err_fmt_len
    call .L86
    jmp  .L85
.L81:
    lea  rcx, [rip + .L17]
    mov  edx, s_err_size_pre_len
    call .L86
    mov  rcx, qword ptr [rip + .L55]
    call .L87
    lea  rcx, [rip + .L18]
    mov  edx, s_err_size_mid_len
    call .L86
    mov  rcx, qword ptr [rip + .L54]
    call .L87
    lea  rcx, [rip + .L19]
    mov  edx, s_err_nl_len
    call .L86
    jmp  .L85
.L82:
    lea  rcx, [rip + .L20]
    mov  edx, s_err_fps_len
    call .L86
    jmp  .L85
.L83:
    lea  rcx, [rip + .L21]
    mov  edx, s_err_start_pre_len
    call .L86
    mov  ecx, dword ptr [rip + .L48]
    call .L87
    lea  rcx, [rip + .L22]
    mov  edx, s_err_start_mid_len
    call .L86
    mov  ecx, dword ptr [rip + .L45]
    call .L87
    lea  rcx, [rip + .L23]
    mov  edx, s_err_start_post_len
    call .L86
    jmp  .L85
.L84:
    lea  rcx, [rip + .L24]
    mov  edx, s_err_buf_len
    call .L86
.L85:
    mov  ecx, 1
    call qword ptr [rip + __imp_ExitProcess]

.L86:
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

.L87:
    push rbp
    mov  rbp, rsp
    sub  rsp, 0x40
    lea  r8, [rip + .L56 + 48]
    mov  rax, rcx
    mov  r9, 10
1:  xor  edx, edx
    div  r9
    add  dl, '0'
    dec  r8
    mov  byte ptr [r8], dl
    test rax, rax
    jnz  1b
    lea  rax, [rip + .L56 + 48]
    mov  rdx, rax
    sub  rdx, r8
    mov  rcx, r8
    call .L86
    leave
    ret

.L88:
    lea  r12, [rip + .L31]
    mov  r13d, -1
    xor  r14d, r14d
.L89:
    cmp  r14d, dword ptr [rip + .L44]
    jae  .L96
    cmp  dword ptr [rip + .L52], 0
    jne  .L93

    mov  byte ptr [r12], 27
    mov  byte ptr [r12 + 1], '['
    add  r12, 2
    lea  eax, [r14 + 1]
    call .L108
    mov  byte ptr [r12], ';'
    mov  byte ptr [r12 + 1], '1'
    mov  byte ptr [r12 + 2], 'H'
    add  r12, 3

    xor  r15d, r15d
.L90:
    cmp  r15d, dword ptr [rip + .L43]
    jae  .L92
    movzx eax, byte ptr [rbx]
    inc  rbx
    cmp  eax, r13d
    je   .L91
    mov  r13d, eax
    mov  rcx, qword ptr [rip + .L10]
    mov  qword ptr [r12], rcx
    add  r12, 7
    lea  rcx, [rip + .L34]
    lea  rdx, [rax + rax*2]
    add  rcx, rdx
    movzx eax, byte ptr [rcx]
    call .L108
    mov  byte ptr [r12], ';'
    inc  r12
    lea  rcx, [rip + .L34]
    mov  eax, r13d
    lea  rdx, [rax + rax*2]
    add  rcx, rdx
    movzx eax, byte ptr [rcx + 1]
    call .L108
    mov  byte ptr [r12], ';'
    inc  r12
    lea  rcx, [rip + .L34]
    mov  eax, r13d
    lea  rdx, [rax + rax*2]
    add  rcx, rdx
    movzx eax, byte ptr [rcx + 2]
    call .L108
    mov  byte ptr [r12], 'm'
    inc  r12
    mov  eax, r13d
.L91:
    shr  eax, 6
    lea  rcx, [rip + .L9]
    mov  al, byte ptr [rcx + rax]
    mov  byte ptr [r12], al
    inc  r12
    inc  r15d
    jmp  .L90
.L92:
    inc  r14d
    jmp  .L89

.L93:
    xor  r15d, r15d
.L94:
    cmp  r15d, dword ptr [rip + .L43]
    jae  .L95
    movzx eax, byte ptr [rbx]
    inc  rbx
    shr  eax, 6
    lea  rcx, [rip + .L9]
    mov  al, byte ptr [rcx + rax]
    mov  byte ptr [r12], al
    inc  r12
    inc  r15d
    jmp  .L94
.L95:
    mov  byte ptr [r12], 10
    inc  r12
    inc  r14d
    jmp  .L89
.L96:
    ret

.L97:
    xor  r8d, r8d
.L98:
    cmp  r8d, 256
    jae  .L107
    mov  eax, r8d
    imul eax, eax, 1000
    xor  edx, edx
    mov  ecx, 255
    div  ecx
    mov  r9d, eax
    xor  r10d, r10d
.L99:
    lea  eax, [r10 + 1]
    cmp  eax, 7
    jae  .L100
    lea  rcx, [rip + .L13]
    movzx edx, word ptr [rcx + rax*2]
    cmp  edx, r9d
    jae  .L101
    inc  r10d
    jmp  .L99
.L100:
    mov  r10d, 5
.L101:
    lea  rcx, [rip + .L13]
    movzx esi, word ptr [rcx + r10*2]
    movzx edi, word ptr [rcx + r10*2 + 2]
    mov  r11d, edi
    sub  r11d, esi
    mov  ecx, r9d
    sub  ecx, esi
    mov  eax, 4096
    test r11d, r11d
    jz   .L102
    imul ecx, ecx, 4096
    mov  eax, ecx
    xor  edx, edx
    div  r11d
.L102:
    mov  r11d, eax
    xor  esi, esi
.L103:
    cmp  esi, 3
    jae  .L106
    lea  rcx, [rip + .L14]
    lea  edi, [r10 + r10*2]
    add  edi, esi
    movzx eax, byte ptr [rcx + rdi]
    movzx edx, byte ptr [rcx + rdi + 3]
    sub  edx, eax
    imul edx, r11d
    sar  edx, 12
    add  eax, edx
    test eax, eax
    jns  .L104
    xor  eax, eax
.L104:
    cmp  eax, 255
    jle  .L105
    mov  eax, 255
.L105:
    lea  rcx, [rip + .L34]
    lea  edi, [r8 + r8*2]
    add  edi, esi
    mov  byte ptr [rcx + rdi], al
    inc  esi
    jmp  .L103
.L106:
    inc  r8d
    jmp  .L98
.L107:
    ret

.L108:
    lea  r10, [rip + .L35 + 8]
    mov  ecx, 10
    test eax, eax
    jnz  .L109
    dec  r10
    mov  byte ptr [r10], '0'
    jmp  .L110
.L109:
    xor  edx, edx
    div  ecx
    add  dl, '0'
    dec  r10
    mov  byte ptr [r10], dl
    test eax, eax
    jnz  .L109
.L110:
    lea  r11, [rip + .L35 + 8]
.L111:
    cmp  r10, r11
    jae  .L112
    mov  al, byte ptr [r10]
    mov  byte ptr [r12], al
    inc  r12
    inc  r10
    jmp  .L111
.L112:
    ret

.L113:
    xor  eax, eax
.L114:
    movzx edx, byte ptr [rdi]
    sub  edx, '0'
    cmp  edx, 9
    ja   .L115
    imul eax, eax, 10
    add  eax, edx
    inc  rdi
    jmp  .L114
.L115:
    ret

.L116:
    cmp  dword ptr [rip + .L47], 0
    je   .L122
    sub  rsp, 8
    push rbx
    push r12
    sub  rsp, 64

    lea  rcx, [rip + .L6]
    lea  rdx, [rip + .L32 + 260]
    mov  r8d, 240
    call qword ptr [rip + __imp_GetEnvironmentVariableA]
    test eax, eax
    jz   .L117
    lea  rax, [rip + .L32 + 260]
    jmp  .L118
.L117:
    lea  rax, [rip + .L7]
.L118:
    mov  rcx, rax
    mov  edx, 0x80000000
    mov  r8d, 1
    xor  r9d, r9d
    mov  qword ptr [rsp + 32], 3
    mov  qword ptr [rsp + 40], 0x80
    mov  qword ptr [rsp + 48], 0
    call qword ptr [rip + __imp_CreateFileA]
    cmp  rax, -1
    je   .L121
    mov  qword ptr [rip + .L59], rax

    mov  rcx, rax
    lea  rdx, [rip + .L61]
    call qword ptr [rip + __imp_GetFileSizeEx]
    test eax, eax
    jz   .L120

    mov  rdx, qword ptr [rip + .L61]
    xor  ecx, ecx
    mov  r8d, 0x3000
    mov  r9d, 4
    call qword ptr [rip + __imp_VirtualAlloc]
    test rax, rax
    jz   .L120
    mov  qword ptr [rip + .L60], rax

    mov  rcx, qword ptr [rip + .L59]
    mov  rdx, rax
    mov  r8, qword ptr [rip + .L61]
    lea  r9, [rip + .L37]
    mov  qword ptr [rsp + 32], 0
    call qword ptr [rip + __imp_ReadFile]

    mov  eax, dword ptr [rip + .L48]
    test eax, eax
    jz   .L119
    mov  eax, 24000
    xor  edx, edx
    div  dword ptr [rip + .L47]
    imul eax, dword ptr [rip + .L48]
    shl  rax, 1
    add  qword ptr [rip + .L60], rax
    sub  qword ptr [rip + .L61], rax

.L119:
    lea  rdi, [rip + .L64]
    xor  eax, eax
    mov  ecx, 3
    rep  stosq
    mov  word ptr [rip + .L64], 1
    mov  word ptr [rip + .L64 + 2], 1
    mov  dword ptr [rip + .L64 + 4], 24000
    mov  dword ptr [rip + .L64 + 8], 48000
    mov  word ptr [rip + .L64 + 12], 2
    mov  word ptr [rip + .L64 + 14], 16
    mov  word ptr [rip + .L64 + 16], 0

    lea  rcx, [rip + .L62]
    mov  edx, -1
    lea  r8, [rip + .L64]
    xor  r9d, r9d
    mov  qword ptr [rsp + 32], 0
    mov  qword ptr [rsp + 40], 0
    call qword ptr [rip + __imp_waveOutOpen]
    test eax, eax
    jnz  .L120

    lea  rdi, [rip + .L65]
    xor  eax, eax
    mov  ecx, 6
    rep  stosq
    mov  rax, qword ptr [rip + .L60]
    mov  qword ptr [rip + .L65], rax
    mov  rax, qword ptr [rip + .L61]
    cmp  rax, 0x7ffff0
    jbe  11f
    mov  eax, 0x7ffff0
11: mov  dword ptr [rip + .L65 + 8], eax

    mov  rcx, qword ptr [rip + .L62]
    lea  rdx, [rip + .L65]
    mov  r8d, 48
    call qword ptr [rip + __imp_waveOutPrepareHeader]
    mov  rcx, qword ptr [rip + .L62]
    lea  rdx, [rip + .L65]
    mov  r8d, 48
    call qword ptr [rip + __imp_waveOutWrite]
    mov  dword ptr [rip + .L63], 1
    jmp  .L121
.L120:
    mov  rcx, qword ptr [rip + .L59]
    call qword ptr [rip + __imp_CloseHandle]
.L121:
    add  rsp, 64
    pop  r12
    pop  rbx
    add  rsp, 8
.L122:
    ret

.L123:
    sub  rsp, 40
    mov  rcx, qword ptr [rip + .L57]
    lea  r9, [rip + .L68]
    mov  qword ptr [rsp + 32], 0
    call qword ptr [rip + __imp_WriteFile]
    add  rsp, 40
    ret

.L124:
    sub  rsp, 40

    mov  ecx, -10
    call qword ptr [rip + __imp_GetStdHandle]
    mov  qword ptr [rip + .L66], rax
    mov  rcx, rax
    lea  rdx, [rip + .L70]
    call qword ptr [rip + __imp_GetConsoleMode]
    test eax, eax
    jz   1f
    mov  eax, dword ptr [rip + .L70]
    mov  dword ptr [rip + .L71], eax
    and  eax, -7
    or   eax, 0x200
    mov  edx, eax
    mov  rcx, qword ptr [rip + .L66]
    call qword ptr [rip + __imp_SetConsoleMode]
    mov  dword ptr [rip + .L72], 1
1:
    mov  dword ptr [rip + .L69], 0

.L125:
    lea  rdx, [rip + .L11]
    mov  r8d, s_clear_len
    call .L136
    lea  rdx, [rip + .L25]
    mov  r8d, s_title_len
    call .L136

    cmp  dword ptr [rip + .L69], 0
    jne  2f
    lea  rdx, [rip + .L26]
    jmp  3f
2:  lea  rdx, [rip + .L27]
3:  mov  r8d, 2
    call .L136
    lea  rdx, [rip + .L28]
    mov  r8d, s_o1_len
    call .L136

    cmp  dword ptr [rip + .L69], 1
    jne  4f
    lea  rdx, [rip + .L26]
    jmp  5f
4:  lea  rdx, [rip + .L27]
5:  mov  r8d, 2
    call .L136
    lea  rdx, [rip + .L29]
    mov  r8d, s_o2_len
    call .L136

    cmp  dword ptr [rip + .L69], 2
    jne  6f
    lea  rdx, [rip + .L26]
    jmp  7f
6:  lea  rdx, [rip + .L27]
7:  mov  r8d, 2
    call .L136
    lea  rdx, [rip + .L30]
    mov  r8d, s_o3_len
    call .L136

.L126:
    lea  rdx, [rip + .L67]
    call .L137
    test eax, eax
    jz   .L133
    cmp  dword ptr [rip + .L68], 1
    jb   .L133
    mov  al, byte ptr [rip + .L67]
    cmp  al, 27
    je   .L127
    cmp  al, 13
    je   .L130
    cmp  al, 10
    je   .L130
    cmp  al, '1'
    je   .L131
    cmp  al, '2'
    je   .L132
    cmp  al, '3'
    je   .L133
    cmp  al, 'q'
    je   .L133
    jmp  .L126

.L127:
    lea  rdx, [rip + .L67 + 1]
    call .L137
    test eax, eax
    jz   .L133
    cmp  dword ptr [rip + .L68], 1
    jb   .L133
    cmp  byte ptr [rip + .L67 + 1], '['
    jne  .L126
    lea  rdx, [rip + .L67 + 2]
    call .L137
    test eax, eax
    jz   .L133
    cmp  dword ptr [rip + .L68], 1
    jb   .L133
    mov  al, byte ptr [rip + .L67 + 2]
    cmp  al, 'A'
    je   .L128
    cmp  al, 'B'
    je   .L129
    jmp  .L126

.L128:
    dec  dword ptr [rip + .L69]
    jns  .L125
    mov  dword ptr [rip + .L69], 2
    jmp  .L125

.L129:
    inc  dword ptr [rip + .L69]
    cmp  dword ptr [rip + .L69], 3
    jb   .L125
    mov  dword ptr [rip + .L69], 0
    jmp  .L125

.L130:
    mov  eax, dword ptr [rip + .L69]
    test eax, eax
    jz   .L131
    cmp  eax, 1
    je   .L132
    jmp  .L133

.L131:
    mov  dword ptr [rip + .L47], 30
    jmp  .L134
.L132:
    mov  dword ptr [rip + .L47], 60
    jmp  .L134

.L133:
    call .L135
    xor  ecx, ecx
    call qword ptr [rip + __imp_ExitProcess]

.L134:
    call .L135
    add  rsp, 40
    ret

.L135:
    cmp  dword ptr [rip + .L72], 0
    je   1f
    mov  rcx, qword ptr [rip + .L66]
    mov  edx, dword ptr [rip + .L71]
    call qword ptr [rip + __imp_SetConsoleMode]
    mov  dword ptr [rip + .L72], 0
1:  ret

.L136:
    sub  rsp, 40
    mov  rcx, qword ptr [rip + .L57]
    lea  r9, [rip + .L68]
    mov  qword ptr [rsp + 32], 0
    call qword ptr [rip + __imp_WriteFile]
    add  rsp, 40
    ret

.L137:
    sub  rsp, 40
    mov  rcx, qword ptr [rip + .L66]
    mov  r8d, 1
    lea  r9, [rip + .L68]
    mov  qword ptr [rsp + 32], 0
    call qword ptr [rip + __imp_ReadFile]
    add  rsp, 40
    ret
