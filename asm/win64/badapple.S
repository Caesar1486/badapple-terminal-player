# badapple.S —— Bad Apple!! 终端字符播放器（Windows x64）
# 构建: bash tools/build_asm.sh windows（as + x86_64-w64-mingw32-ld）
# 参数: 环境变量 BADAPPLE_FPS / BADAPPLE_START / BADAPPLE_LIMIT / BADAPPLE_PLAIN / BADAPPLE_FILE / BADAPPLE_PCM
# 依赖: kernel32、winmm
.intel_syntax noprefix
.globl _start

.section .data
def_path: .asciz "data\\frames.bin"
def_fps:  .asciz "30"
env_file:  .asciz "BADAPPLE_FILE"
env_fps:   .asciz "BADAPPLE_FPS"
env_start: .asciz "BADAPPLE_START"
env_limit: .asciz "BADAPPLE_LIMIT"
env_plain: .asciz "BADAPPLE_PLAIN"
env_pcm:   .asciz "BADAPPLE_PCM"
def_pcm:   .asciz "assets\\audio.pcm"
def_frames60: .asciz "data\\frames60.bin"

shade: .byte ' ','.','*','#'
esc_col: .byte 27,'[','3','8',';','2',';',0
s_clear: .byte 27,'[','2','J',27,'[','H'
s_clear_len = . - s_clear
s_restore: .byte 27,'[','0','m',10
s_restore_len = . - s_restore

anc_x:   .word 0,180,380,580,750,880,1000
anc_rgb: .byte 59,10,10, 122,31,31, 181,70,46, 217,130,74
         .byte 232,176,106, 242,217,168, 251,243,226

.section .data
s_err_open: .ascii "打不开帧数据文件\n"
s_err_open_len = . - s_err_open
s_err_fmt:  .ascii "帧数据格式不对（需要 BADP v2）\n"
s_err_fmt_len = . - s_err_fmt
s_err_size_pre: .ascii "帧文件长度不符：期望 "
s_err_size_pre_len = . - s_err_size_pre
s_err_size_mid: .ascii "，实际 "
s_err_size_mid_len = . - s_err_size_mid
s_err_nl: .ascii "\n"
s_err_nl_len = . - s_err_nl
s_err_fps: .ascii "fps 只能是 30、60 或 0\n"
s_err_fps_len = . - s_err_fps
s_err_start_pre: .ascii "起始帧超出总帧数："
s_err_start_pre_len = . - s_err_start_pre
s_err_start_mid: .ascii "，共 "
s_err_start_mid_len = . - s_err_start_mid
s_err_start_post: .ascii " 帧\n"
s_err_start_post_len = . - s_err_start_post
s_err_buf: .ascii "分辨率超出输出缓冲上限（宽×高×20 > 262144）\n"
s_err_buf_len = . - s_err_buf

s_title: .ascii "Bad Apple!! terminal player\n"
s_title_len = . - s_title
s_mark:  .ascii "> "
s_blank: .ascii "  "
s_o1: .ascii "1) 30 fps\n"
s_o1_len = . - s_o1
s_o2: .ascii "2) 60 fps\n"
s_o2_len = . - s_o2
s_o3: .ascii "3) quit\n"
s_o3_len = . - s_o3
cmod:   .long 0

.section .bss
.align 64
outbuf:     .skip 262144
pathbuf:    .skip 512
numstr:     .skip 64
lut:        .skip 768
scratch:    .skip 64
mode:       .skip 4
written:    .skip 8
sizebuf:    .skip 16
freq:       .skip 8
cnt:        .skip 8
t0:         .skip 8
interval:   .skip 8
req_ms:     .skip 8

g_w:      .skip 4
g_h:      .skip 4
g_count:  .skip 4
g_fsz:    .skip 4
g_fps:    .skip 4
g_start:  .skip 4
g_limit:  .skip 4
g_end:    .skip 4
g_cur:    .skip 4
g_plain:  .skip 4
g_base:   .skip 8
.balign 8
g_size:   .skip 8
g_expect: .skip 8
numbuf:   .skip 64
hout:     .skip 8
hfile:    .skip 8
hpcm:     .skip 8
pcm_base: .skip 8
pcm_len:  .skip 8
hwo:      .skip 8
audio_ok: .skip 4
wfx:      .skip 24
whdr:     .skip 64

hin: .skip 8
menu_key: .skip 8
menu_n: .skip 4
menu_sel: .skip 4
inmode: .skip 4
old_inmode: .skip 4
raw_on: .skip 4
env_fps_set: .skip 4
file_set: .skip 4

.section .text
_start:
    and  rsp, -16
    sub  rsp, 32                      # 影子空间 + 对齐

    # stdout
    mov  ecx, -11
    call qword ptr [rip + __imp_GetStdHandle]
    mov  qword ptr [rip + hout], rax
    # 打开 VT 处理
    mov  rcx, rax
    lea  rdx, [rip + mode]
    call qword ptr [rip + __imp_GetConsoleMode]
    test eax, eax
    jz   1f
    mov  edx, dword ptr [rip + mode]
    or   edx, 4
    mov  rcx, qword ptr [rip + hout]
    call qword ptr [rip + __imp_SetConsoleMode]
1:

    # 默认参数
    lea  rax, [rip + def_path]
    mov  qword ptr [rip + pathbuf], rax
    mov  dword ptr [rip + g_fps], 30
    mov  dword ptr [rip + g_start], 0
    mov  dword ptr [rip + g_limit], 0x7fffffff

    # 环境变量覆盖
    lea  rcx, [rip + env_file]
    lea  rdx, [rip + pathbuf + 8]
    mov  r8d, 500
    call qword ptr [rip + __imp_GetEnvironmentVariableA]
    test eax, eax
    jz   2f
    lea  rax, [rip + pathbuf + 8]
    mov  qword ptr [rip + pathbuf], rax
    mov  dword ptr [rip + file_set], 1
2:  lea  rcx, [rip + env_fps]
    lea  rdx, [rip + numstr]
    mov  r8d, 60
    call qword ptr [rip + __imp_GetEnvironmentVariableA]
    test eax, eax
    jz   3f
    lea  rdi, [rip + numstr]
    call atoi
    mov  dword ptr [rip + g_fps], eax
    mov  dword ptr [rip + env_fps_set], 1
3:  lea  rcx, [rip + env_start]
    lea  rdx, [rip + numstr]
    mov  r8d, 60
    call qword ptr [rip + __imp_GetEnvironmentVariableA]
    test eax, eax
    jz   4f
    lea  rdi, [rip + numstr]
    call atoi
    mov  dword ptr [rip + g_start], eax
4:  lea  rcx, [rip + env_limit]
    lea  rdx, [rip + numstr]
    mov  r8d, 60
    call qword ptr [rip + __imp_GetEnvironmentVariableA]
    test eax, eax
    jz   5f
    lea  rdi, [rip + numstr]
    call atoi
    mov  dword ptr [rip + g_limit], eax
5:  lea  rcx, [rip + env_plain]
    lea  rdx, [rip + numstr]
    mov  r8d, 60
    call qword ptr [rip + __imp_GetEnvironmentVariableA]
    test eax, eax
    jz   6f
    cmp  byte ptr [rip + numstr], '1'
    jne  6f
    mov  dword ptr [rip + g_plain], 1
6:  cmp  dword ptr [rip + env_fps_set], 0
    je   65f
    mov  eax, dword ptr [rip + g_fps]
    test eax, eax
    jz   65f
    cmp  eax, 30
    je   65f
    cmp  eax, 60
    je   65f
    jmp  err_fps
65:

7:
    cmp  dword ptr [rip + file_set], 0
    jne  8f
    cmp  dword ptr [rip + g_fps], 60
    jb   8f
    lea  rax, [rip + def_frames60]
    mov  qword ptr [rip + pathbuf], rax
8:

    # 打开文件
    mov  rcx, qword ptr [rip + pathbuf]
    mov  edx, 0x80000000              # GENERIC_READ
    mov  r8d, 1                       # FILE_SHARE_READ
    xor  r9d, r9d
    mov  qword ptr [rsp + 32], 3      # OPEN_EXISTING
    mov  qword ptr [rsp + 40], 0x80   # FILE_ATTRIBUTE_NORMAL
    mov  qword ptr [rsp + 48], 0
    call qword ptr [rip + __imp_CreateFileA]
    cmp  rax, -1
    je   err_open
    mov  qword ptr [rip + hfile], rax

    mov  rcx, rax
    lea  rdx, [rip + sizebuf]
    call qword ptr [rip + __imp_GetFileSizeEx]
    mov  rsi, qword ptr [rip + sizebuf]   # 文件长度
    mov  qword ptr [rip + g_size], rsi

    # 分配并读入
    xor  ecx, ecx
    mov  rdx, rsi
    mov  r8d, 0x3000                  # MEM_COMMIT|MEM_RESERVE
    mov  r9d, 4                       # PAGE_READWRITE
    call qword ptr [rip + __imp_VirtualAlloc]
    test rax, rax
    jz   done
    mov  qword ptr [rip + g_base], rax

    mov  rcx, qword ptr [rip + hfile]
    mov  rdx, rax
    mov  r8d, esi
    lea  r9, [rip + written]
    mov  qword ptr [rsp + 32], 0
    call qword ptr [rip + __imp_ReadFile]

    mov  rbx, qword ptr [rip + g_base]

    # 校验
    cmp  dword ptr [rbx], 0x50444142
    jne  err_fmt
    cmp  word ptr [rbx + 4], 2
    jne  err_fmt
    movzx eax, word ptr [rbx + 6]
    mov  dword ptr [rip + g_w], eax
    movzx eax, word ptr [rbx + 8]
    mov  dword ptr [rip + g_h], eax
    mov  eax, dword ptr [rbx + 10]
    mov  dword ptr [rip + g_count], eax
    mov  ecx, dword ptr [rip + g_w]
    imul ecx, dword ptr [rip + g_h]
    mov  dword ptr [rip + g_fsz], ecx

    cmp  dword ptr [rip + g_w], 0
    je   err_fmt
    cmp  dword ptr [rip + g_h], 0
    je   err_fmt
    cmp  dword ptr [rip + g_count], 0
    je   err_fmt

    mov  eax, dword ptr [rip + g_fsz]
    mov  ecx, eax
    mov  eax, dword ptr [rip + g_count]
    imul rcx, rax
    add  rcx, 14
    mov  qword ptr [rip + g_expect], rcx
    cmp  rcx, qword ptr [rip + g_size]
    jne  err_size

    mov  eax, dword ptr [rip + g_fsz]
    mov  rcx, rax
    imul rcx, rcx, 20
    cmp  rcx, 262144
    ja   err_buf

    call build_lut


    # start/end
    mov  eax, dword ptr [rip + g_start]
    cmp  eax, dword ptr [rip + g_count]
    jb   7f
    jmp  err_start
7:  mov  dword ptr [rip + g_start], eax
    mov  dword ptr [rip + g_cur], eax
    add  eax, dword ptr [rip + g_limit]
    mov  ecx, dword ptr [rip + g_count]
    cmp  eax, ecx
    jb   8f
    mov  eax, ecx
8:  mov  dword ptr [rip + g_end], eax

    call audio_init

    # 频率
    lea  rcx, [rip + freq]
    call qword ptr [rip + __imp_QueryPerformanceFrequency]
    # 间隔 = freq / fps
    mov  eax, dword ptr [rip + g_fps]
    test eax, eax
    jz   9f
    mov  rax, qword ptr [rip + freq]
    xor  edx, edx
    mov  ecx, dword ptr [rip + g_fps]
    div  rcx
    mov  qword ptr [rip + interval], rax
    lea  rcx, [rip + cnt]
    call qword ptr [rip + __imp_QueryPerformanceCounter]
    mov  rax, qword ptr [rip + cnt]
    mov  qword ptr [rip + t0], rax
9:

    cmp  dword ptr [rip + g_plain], 0
    jne  10f
    mov  rcx, qword ptr [rip + hout]
    lea  rdx, [rip + s_clear]
    mov  r8d, s_clear_len
    lea  r9, [rip + written]
    mov  qword ptr [rsp + 32], 0
    call qword ptr [rip + __imp_WriteFile]
10:
play_loop:
    mov  eax, dword ptr [rip + g_cur]
    cmp  eax, dword ptr [rip + g_end]
    jae  finish

    mov  ecx, dword ptr [rip + g_fsz]
    imul rax, rcx
    mov  rbx, qword ptr [rip + g_base]
    lea  rbx, [rbx + rax + 14]

    call render_frame

    mov  rcx, qword ptr [rip + hout]
    lea  rdx, [rip + outbuf]
    mov  r8, r12
    sub  r8, rdx
    lea  r9, [rip + written]
    mov  qword ptr [rsp + 32], 0
    call qword ptr [rip + __imp_WriteFile]

    # 定时
    cmp  dword ptr [rip + g_fps], 0
    je   advance
    lea  rcx, [rip + cnt]
    call qword ptr [rip + __imp_QueryPerformanceCounter]
    mov  rax, qword ptr [rip + cnt]
    sub  rax, qword ptr [rip + t0]
    # 目标 = (cur-start+1)*interval
    mov  ecx, dword ptr [rip + g_cur]
    sub  ecx, dword ptr [rip + g_start]
    inc  ecx
    mov  rdx, qword ptr [rip + interval]
    imul rdx, rcx
    sub  rdx, rax                     # 还差多少 tick
    jle  advance
    # ms = ticks * 1000 / freq
    imul rdx, rdx, 1000
    mov  rax, rdx
    xor  edx, edx
    div  qword ptr [rip + freq]
    test eax, eax
    jz   advance
    mov  ecx, eax
    call qword ptr [rip + __imp_Sleep]
advance:
    inc  dword ptr [rip + g_cur]
    jmp  play_loop

finish:
    cmp  dword ptr [rip + g_plain], 0
    jne  done
    mov  rcx, qword ptr [rip + hout]
    lea  rdx, [rip + s_restore]
    mov  r8d, s_restore_len
    lea  r9, [rip + written]
    mov  qword ptr [rsp + 32], 0
    call qword ptr [rip + __imp_WriteFile]
done:
    xor  ecx, ecx
    call qword ptr [rip + __imp_ExitProcess]

err_open:
    lea  rcx, [rip + s_err_open]
    mov  edx, s_err_open_len
    call err_str
    jmp  err_exit1
err_fmt:
    lea  rcx, [rip + s_err_fmt]
    mov  edx, s_err_fmt_len
    call err_str
    jmp  err_exit1
err_size:
    lea  rcx, [rip + s_err_size_pre]
    mov  edx, s_err_size_pre_len
    call err_str
    mov  rcx, qword ptr [rip + g_expect]
    call err_num
    lea  rcx, [rip + s_err_size_mid]
    mov  edx, s_err_size_mid_len
    call err_str
    mov  rcx, qword ptr [rip + g_size]
    call err_num
    lea  rcx, [rip + s_err_nl]
    mov  edx, s_err_nl_len
    call err_str
    jmp  err_exit1
err_fps:
    lea  rcx, [rip + s_err_fps]
    mov  edx, s_err_fps_len
    call err_str
    jmp  err_exit1
err_start:
    lea  rcx, [rip + s_err_start_pre]
    mov  edx, s_err_start_pre_len
    call err_str
    mov  ecx, dword ptr [rip + g_start]
    call err_num
    lea  rcx, [rip + s_err_start_mid]
    mov  edx, s_err_start_mid_len
    call err_str
    mov  ecx, dword ptr [rip + g_count]
    call err_num
    lea  rcx, [rip + s_err_start_post]
    mov  edx, s_err_start_post_len
    call err_str
    jmp  err_exit1
err_buf:
    lea  rcx, [rip + s_err_buf]
    mov  edx, s_err_buf_len
    call err_str
err_exit1:
    mov  ecx, 1
    call qword ptr [rip + __imp_ExitProcess]

err_str:                            # rcx=串 rdx=长度 -> stderr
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

err_num:                            # rcx=无符号数 -> stderr
    push rbp
    mov  rbp, rsp
    sub  rsp, 0x40
    lea  r8, [rip + numbuf + 48]
    mov  rax, rcx
    mov  r9, 10
1:  xor  edx, edx
    div  r9
    add  dl, '0'
    dec  r8
    mov  byte ptr [r8], dl
    test rax, rax
    jnz  1b
    lea  rax, [rip + numbuf + 48]
    mov  rdx, rax
    sub  rdx, r8
    mov  rcx, r8
    call err_str
    leave
    ret

# ---------------------------------------------------------------- 渲染
render_frame:
    lea  r12, [rip + outbuf]
    mov  r13d, -1
    xor  r14d, r14d
row_loop:
    cmp  r14d, dword ptr [rip + g_h]
    jae  row_done
    cmp  dword ptr [rip + g_plain], 0
    jne  row_plain

    mov  byte ptr [r12], 27
    mov  byte ptr [r12 + 1], '['
    add  r12, 2
    lea  eax, [r14 + 1]
    call emit_u32
    mov  byte ptr [r12], ';'
    mov  byte ptr [r12 + 1], '1'
    mov  byte ptr [r12 + 2], 'H'
    add  r12, 3

    xor  r15d, r15d
col_loop:
    cmp  r15d, dword ptr [rip + g_w]
    jae  col_done
    movzx eax, byte ptr [rbx]
    inc  rbx
    cmp  eax, r13d
    je   same_color
    mov  r13d, eax
    mov  rcx, qword ptr [rip + esc_col]
    mov  qword ptr [r12], rcx
    add  r12, 7
    lea  rcx, [rip + lut]
    lea  rdx, [rax + rax*2]
    add  rcx, rdx
    movzx eax, byte ptr [rcx]
    call emit_u32
    mov  byte ptr [r12], ';'
    inc  r12
    lea  rcx, [rip + lut]
    mov  eax, r13d
    lea  rdx, [rax + rax*2]
    add  rcx, rdx
    movzx eax, byte ptr [rcx + 1]
    call emit_u32
    mov  byte ptr [r12], ';'
    inc  r12
    lea  rcx, [rip + lut]
    mov  eax, r13d
    lea  rdx, [rax + rax*2]
    add  rcx, rdx
    movzx eax, byte ptr [rcx + 2]
    call emit_u32
    mov  byte ptr [r12], 'm'
    inc  r12
    mov  eax, r13d
same_color:
    shr  eax, 6
    lea  rcx, [rip + shade]
    mov  al, byte ptr [rcx + rax]
    mov  byte ptr [r12], al
    inc  r12
    inc  r15d
    jmp  col_loop
col_done:
    inc  r14d
    jmp  row_loop

row_plain:
    xor  r15d, r15d
colp:
    cmp  r15d, dword ptr [rip + g_w]
    jae  colp_done
    movzx eax, byte ptr [rbx]
    inc  rbx
    shr  eax, 6
    lea  rcx, [rip + shade]
    mov  al, byte ptr [rcx + rax]
    mov  byte ptr [r12], al
    inc  r12
    inc  r15d
    jmp  colp
colp_done:
    mov  byte ptr [r12], 10
    inc  r12
    inc  r14d
    jmp  row_loop
row_done:
    ret

# ---------------------------------------------------------------- 色表
build_lut:
    xor  r8d, r8d
lut_l:
    cmp  r8d, 256
    jae  lut_done
    mov  eax, r8d
    imul eax, eax, 1000
    xor  edx, edx
    mov  ecx, 255
    div  ecx
    mov  r9d, eax
    xor  r10d, r10d
lut_find:
    lea  eax, [r10 + 1]
    cmp  eax, 7
    jae  lut_last
    lea  rcx, [rip + anc_x]
    movzx edx, word ptr [rcx + rax*2]
    cmp  edx, r9d
    jae  lut_found
    inc  r10d
    jmp  lut_find
lut_last:
    mov  r10d, 5
lut_found:
    lea  rcx, [rip + anc_x]
    movzx esi, word ptr [rcx + r10*2]
    movzx edi, word ptr [rcx + r10*2 + 2]
    mov  r11d, edi
    sub  r11d, esi
    mov  ecx, r9d
    sub  ecx, esi
    mov  eax, 4096
    test r11d, r11d
    jz   lut_k
    imul ecx, ecx, 4096
    mov  eax, ecx
    xor  edx, edx
    div  r11d
lut_k:
    mov  r11d, eax
    xor  esi, esi
lut_c:
    cmp  esi, 3
    jae  lut_cdone
    lea  rcx, [rip + anc_rgb]
    lea  edi, [r10 + r10*2]
    add  edi, esi
    movzx eax, byte ptr [rcx + rdi]
    movzx edx, byte ptr [rcx + rdi + 3]
    sub  edx, eax
    imul edx, r11d
    sar  edx, 12
    add  eax, edx
    test eax, eax
    jns  lut_hi
    xor  eax, eax
lut_hi:
    cmp  eax, 255
    jle  lut_store
    mov  eax, 255
lut_store:
    lea  rcx, [rip + lut]
    lea  edi, [r8 + r8*2]
    add  edi, esi
    mov  byte ptr [rcx + rdi], al
    inc  esi
    jmp  lut_c
lut_cdone:
    inc  r8d
    jmp  lut_l
lut_done:
    ret

# ---------------------------------------------------------------- 工具
emit_u32:
    lea  r10, [rip + scratch + 8]
    mov  ecx, 10
    test eax, eax
    jnz  dg
    dec  r10
    mov  byte ptr [r10], '0'
    jmp  cp
dg:
    xor  edx, edx
    div  ecx
    add  dl, '0'
    dec  r10
    mov  byte ptr [r10], dl
    test eax, eax
    jnz  dg
cp:
    lea  r11, [rip + scratch + 8]
cpl:
    cmp  r10, r11
    jae  cpd
    mov  al, byte ptr [r10]
    mov  byte ptr [r12], al
    inc  r12
    inc  r10
    jmp  cpl
cpd:
    ret

atoi:
    xor  eax, eax
atoil:
    movzx edx, byte ptr [rdi]
    sub  edx, '0'
    cmp  edx, 9
    ja   atoid
    imul eax, eax, 10
    add  eax, edx
    inc  rdi
    jmp  atoil
atoid:
    ret


# ---------------------------------------------------------------- 音频
# 整条音轨一次性交给 waveOut，画面按自己的节奏跑。
audio_init:
    cmp  dword ptr [rip + g_fps], 0
    je   .La_out0
    sub  rsp, 8
    push rbx
    push r12
    sub  rsp, 64

    lea  rcx, [rip + env_pcm]
    lea  rdx, [rip + pathbuf + 260]
    mov  r8d, 240
    call qword ptr [rip + __imp_GetEnvironmentVariableA]
    test eax, eax
    jz   .La_def
    lea  rax, [rip + pathbuf + 260]
    jmp  .La_open
.La_def:
    lea  rax, [rip + def_pcm]
.La_open:
    mov  rcx, rax
    mov  edx, 0x80000000
    mov  r8d, 1
    xor  r9d, r9d
    mov  qword ptr [rsp + 32], 3
    mov  qword ptr [rsp + 40], 0x80
    mov  qword ptr [rsp + 48], 0
    call qword ptr [rip + __imp_CreateFileA]
    cmp  rax, -1
    je   .La_out
    mov  qword ptr [rip + hpcm], rax

    mov  rcx, rax
    lea  rdx, [rip + pcm_len]
    call qword ptr [rip + __imp_GetFileSizeEx]
    test eax, eax
    jz   .La_close

    mov  rdx, qword ptr [rip + pcm_len]
    xor  ecx, ecx
    mov  r8d, 0x3000
    mov  r9d, 4
    call qword ptr [rip + __imp_VirtualAlloc]
    test rax, rax
    jz   .La_close
    mov  qword ptr [rip + pcm_base], rax

    mov  rcx, qword ptr [rip + hpcm]
    mov  rdx, rax
    mov  r8, qword ptr [rip + pcm_len]
    lea  r9, [rip + written]
    mov  qword ptr [rsp + 32], 0
    call qword ptr [rip + __imp_ReadFile]

    # 从第 start 帧开始放，音频也跳过对应字节
    mov  eax, dword ptr [rip + g_start]
    test eax, eax
    jz   .La_fmt
    mov  eax, 24000
    xor  edx, edx
    div  dword ptr [rip + g_fps]
    imul eax, dword ptr [rip + g_start]
    shl  rax, 1
    add  qword ptr [rip + pcm_base], rax
    sub  qword ptr [rip + pcm_len], rax

.La_fmt:
    lea  rdi, [rip + wfx]
    xor  eax, eax
    mov  ecx, 3
    rep  stosq
    mov  word ptr [rip + wfx], 1
    mov  word ptr [rip + wfx + 2], 1
    mov  dword ptr [rip + wfx + 4], 24000
    mov  dword ptr [rip + wfx + 8], 48000
    mov  word ptr [rip + wfx + 12], 2
    mov  word ptr [rip + wfx + 14], 16
    mov  word ptr [rip + wfx + 16], 0

    lea  rcx, [rip + hwo]
    mov  edx, -1
    lea  r8, [rip + wfx]
    xor  r9d, r9d
    mov  qword ptr [rsp + 32], 0
    mov  qword ptr [rsp + 40], 0
    call qword ptr [rip + __imp_waveOutOpen]
    test eax, eax
    jnz  .La_close

    lea  rdi, [rip + whdr]
    xor  eax, eax
    mov  ecx, 6
    rep  stosq
    mov  rax, qword ptr [rip + pcm_base]
    mov  qword ptr [rip + whdr], rax
    mov  rax, qword ptr [rip + pcm_len]
    cmp  rax, 0x7ffff0
    jbe  11f
    mov  eax, 0x7ffff0
11: mov  dword ptr [rip + whdr + 8], eax

    mov  rcx, qword ptr [rip + hwo]
    lea  rdx, [rip + whdr]
    mov  r8d, 48
    call qword ptr [rip + __imp_waveOutPrepareHeader]
    mov  rcx, qword ptr [rip + hwo]
    lea  rdx, [rip + whdr]
    mov  r8d, 48
    call qword ptr [rip + __imp_waveOutWrite]
    mov  dword ptr [rip + audio_ok], 1
    jmp  .La_out
.La_close:
    mov  rcx, qword ptr [rip + hpcm]
    call qword ptr [rip + __imp_CloseHandle]
.La_out:
    add  rsp, 64
    pop  r12
    pop  rbx
    add  rsp, 8
.La_out0:
    ret

.Lw_splash_write:
    sub  rsp, 40
    mov  rcx, qword ptr [rip + hout]
    lea  r9, [rip + menu_n]
    mov  qword ptr [rsp + 32], 0
    call qword ptr [rip + __imp_WriteFile]
    add  rsp, 40
    ret

show_menu:
    sub  rsp, 40
    # 控制台输入切原始模式，方向键作为 VT 序列逐字节到达
    mov  ecx, -10
    call qword ptr [rip + __imp_GetStdHandle]
    mov  qword ptr [rip + hin], rax
    mov  rcx, rax
    lea  rdx, [rip + inmode]
    call qword ptr [rip + __imp_GetConsoleMode]
    test eax, eax
    jz   1f
    mov  eax, dword ptr [rip + inmode]
    mov  dword ptr [rip + old_inmode], eax
    and  eax, -7                      # 关 ENABLE_LINE_INPUT|ENABLE_ECHO_INPUT
    or   eax, 0x200                   # 开 ENABLE_VIRTUAL_TERMINAL_INPUT
    mov  edx, eax
    mov  rcx, qword ptr [rip + hin]
    call qword ptr [rip + __imp_SetConsoleMode]
    mov  dword ptr [rip + raw_on], 1
1:
    mov  dword ptr [rip + menu_sel], 0

.Lwm_redraw:
    lea  rdx, [rip + s_clear]
    mov  r8d, s_clear_len
    call .Lwm_write
    lea  rdx, [rip + s_title]
    mov  r8d, s_title_len
    call .Lwm_write

    cmp  dword ptr [rip + menu_sel], 0
    jne  2f
    lea  rdx, [rip + s_mark]
    jmp  3f
2:  lea  rdx, [rip + s_blank]
3:  mov  r8d, 2
    call .Lwm_write
    lea  rdx, [rip + s_o1]
    mov  r8d, s_o1_len
    call .Lwm_write

    cmp  dword ptr [rip + menu_sel], 1
    jne  4f
    lea  rdx, [rip + s_mark]
    jmp  5f
4:  lea  rdx, [rip + s_blank]
5:  mov  r8d, 2
    call .Lwm_write
    lea  rdx, [rip + s_o2]
    mov  r8d, s_o2_len
    call .Lwm_write

    cmp  dword ptr [rip + menu_sel], 2
    jne  6f
    lea  rdx, [rip + s_mark]
    jmp  7f
6:  lea  rdx, [rip + s_blank]
7:  mov  r8d, 2
    call .Lwm_write
    lea  rdx, [rip + s_o3]
    mov  r8d, s_o3_len
    call .Lwm_write

.Lwm_read:
    lea  rdx, [rip + menu_key]
    call .Lwm_read1
    test eax, eax
    jz   .Lwm_quit
    cmp  dword ptr [rip + menu_n], 1
    jb   .Lwm_quit
    mov  al, byte ptr [rip + menu_key]
    cmp  al, 27
    je   .Lwm_esc
    cmp  al, 13
    je   .Lwm_enter
    cmp  al, 10
    je   .Lwm_enter
    cmp  al, '1'
    je   .Lwm_30
    cmp  al, '2'
    je   .Lwm_60
    cmp  al, '3'
    je   .Lwm_quit
    cmp  al, 'q'
    je   .Lwm_quit
    jmp  .Lwm_read

.Lwm_esc:
    lea  rdx, [rip + menu_key + 1]
    call .Lwm_read1
    test eax, eax
    jz   .Lwm_quit
    cmp  dword ptr [rip + menu_n], 1
    jb   .Lwm_quit
    cmp  byte ptr [rip + menu_key + 1], '['
    jne  .Lwm_read
    lea  rdx, [rip + menu_key + 2]
    call .Lwm_read1
    test eax, eax
    jz   .Lwm_quit
    cmp  dword ptr [rip + menu_n], 1
    jb   .Lwm_quit
    mov  al, byte ptr [rip + menu_key + 2]
    cmp  al, 'A'
    je   .Lwm_up
    cmp  al, 'B'
    je   .Lwm_down
    jmp  .Lwm_read

.Lwm_up:
    dec  dword ptr [rip + menu_sel]
    jns  .Lwm_redraw
    mov  dword ptr [rip + menu_sel], 2
    jmp  .Lwm_redraw

.Lwm_down:
    inc  dword ptr [rip + menu_sel]
    cmp  dword ptr [rip + menu_sel], 3
    jb   .Lwm_redraw
    mov  dword ptr [rip + menu_sel], 0
    jmp  .Lwm_redraw

.Lwm_enter:
    mov  eax, dword ptr [rip + menu_sel]
    test eax, eax
    jz   .Lwm_30
    cmp  eax, 1
    je   .Lwm_60
    jmp  .Lwm_quit

.Lwm_30:
    mov  dword ptr [rip + g_fps], 30
    jmp  .Lwm_restore_ret
.Lwm_60:
    mov  dword ptr [rip + g_fps], 60
    jmp  .Lwm_restore_ret

.Lwm_quit:
    call .Lwm_restore
    xor  ecx, ecx
    call qword ptr [rip + __imp_ExitProcess]

.Lwm_restore_ret:
    call .Lwm_restore
    add  rsp, 40
    ret

.Lwm_restore:
    cmp  dword ptr [rip + raw_on], 0
    je   1f
    mov  rcx, qword ptr [rip + hin]
    mov  edx, dword ptr [rip + old_inmode]
    call qword ptr [rip + __imp_SetConsoleMode]
    mov  dword ptr [rip + raw_on], 0
1:  ret

.Lwm_write:
    sub  rsp, 40
    mov  rcx, qword ptr [rip + hout]
    lea  r9, [rip + menu_n]
    mov  qword ptr [rsp + 32], 0
    call qword ptr [rip + __imp_WriteFile]
    add  rsp, 40
    ret

.Lwm_read1:
    sub  rsp, 40
    mov  rcx, qword ptr [rip + hin]
    mov  r8d, 1
    lea  r9, [rip + menu_n]
    mov  qword ptr [rsp + 32], 0
    call qword ptr [rip + __imp_ReadFile]
    add  rsp, 40
    ret
