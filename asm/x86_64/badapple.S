# badapple.S —— 纯汇编 Bad Apple!! 终端播放器（x86_64 Linux）
#
# 不链接 C 运行时、不调用任何 C 函数。画面走系统调用写终端，声音直接调 ALSA
# 的 snd_pcm_* 接口推 PCM，整份播放器只有这一个 .S 文件。
#
# 汇编: as --64 -o badapple.o badapple.S
# 链接: ld -o badapple_asm badapple.o -dynamic-linker /lib64/ld-linux-x86-64.so.2 \
#           -L/usr/lib/x86_64-linux-gnu -lasound
# 运行: ./badapple_asm [--fps N] [--start F] [--limit N] [--plain]
#                      [--file 路径] [--pcm 路径] [--device 名字] [--no-audio]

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

# ---------------------------------------------------------------- 只读
.section .rodata
def_path: .asciz "data/frames.bin"
def_pcm:  .asciz "assets/audio.pcm"
def_frames60: .asciz "data/frames60.bin"
def_dev:  .asciz "default"

s_usage:
    .ascii "用法: ./badapple_asm [--fps N] [--start F] [--limit N] [--plain]\n"
    .ascii "                     [--file 路径] [--pcm 路径] [--device 名字] [--no-audio]\n"
s_usage_len = . - s_usage
s_err_open: .ascii "打不开帧数据文件\n"
s_err_open_len = . - s_err_open
s_err_fmt:  .ascii "帧数据格式不对（需要 BADP v2）\n"
s_err_fmt_len = . - s_err_fmt
s_nopcm:    .ascii "找不到 PCM 文件，本次静音播放\n"
s_nopcm_len = . - s_nopcm
s_alsafail: .ascii "音频设备打不开，本次静音播放\n"
s_alsafail_len = . - s_alsafail

shade: .byte '#','*','.',' '

anc_x:  .word 0,180,380,580,750,880,1000
anc_rgb:
    .byte 59,10,10,     122,31,31,     181,70,46,    217,130,74
    .byte 232,176,106,  242,217,168,  251,243,226

esc_col: .byte 27,'[','3','8',';','2',';',0

o_file:   .asciz "--file"
o_fps:    .asciz "--fps"
o_start:  .asciz "--start"
o_limit:  .asciz "--limit"
o_pcm:    .asciz "--pcm"
o_device: .asciz "--device"
o_plain:  .asciz "--plain"
o_noaudio:.asciz "--no-audio"
o_help:   .asciz "--help"

s_clear:   .byte 27,'[','2','J',27,'[','H'
s_clear_len = . - s_clear
s_restore: .byte 27,'[','0','m',10
s_restore_len = . - s_restore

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

# ---------------------------------------------------------------- 可写
.section .bss
.align 64
outbuf:  .skip 262144
lut:     .skip 768
scratch: .skip 64
statbuf: .skip 160
ts:      .skip 16
req:     .skip 16
params:  .skip 8
menu_key: .skip 8
menu_sel: .skip 4
menu_term: .skip 64
menu_raw: .skip 64

g_path:  .skip 8
g_pcm:   .skip 8
g_pcm_set:.skip 4
g_file_set:.skip 4
g_dev:   .skip 8
g_fps:   .skip 4
g_start: .skip 4
g_end:   .skip 4
g_limit: .skip 4
g_cur:   .skip 4
g_plain: .skip 4
g_noaudio: .skip 4
g_audio_on: .skip 4
g_w:     .skip 4
g_h:     .skip 4
g_count: .skip 4
g_fsz:   .skip 4
g_base:  .skip 8
g_pcmbuf:.skip 8
g_pcmlen:.skip 8
g_pcmpos:.skip 8
g_pcmhnd:.skip 8
g_params:.skip 8
g_interval: .skip 8
g_t0:    .skip 8
rate:    .skip 4

# ---------------------------------------------------------------- 代码
.section .text
_start:
    mov  r14, qword ptr [rsp]        # argc
    lea  r15, [rsp + 8]              # argv

    lea  rax, [rip + def_path]
    mov  qword ptr [rip + g_path], rax
    lea  rax, [rip + def_pcm]
    mov  qword ptr [rip + g_pcm], rax
    lea  rax, [rip + def_dev]
    mov  qword ptr [rip + g_dev], rax
    mov  dword ptr [rip + g_fps], 30
    mov  dword ptr [rip + g_limit], 0x7fffffff
    mov  rcx, 1

.Lparse:
    cmp  rcx, r14
    jae  .Lparse_done
    mov  r12, qword ptr [r15 + rcx*8]
    mov  rdi, r12
    lea  rsi, [rip + o_file]
    call streq
    test eax, eax
    jnz  .Lopt_file
    mov  rdi, r12
    lea  rsi, [rip + o_fps]
    call streq
    test eax, eax
    jnz  .Lopt_fps
    mov  rdi, r12
    lea  rsi, [rip + o_start]
    call streq
    test eax, eax
    jnz  .Lopt_start
    mov  rdi, r12
    lea  rsi, [rip + o_limit]
    call streq
    test eax, eax
    jnz  .Lopt_limit
    mov  rdi, r12
    lea  rsi, [rip + o_pcm]
    call streq
    test eax, eax
    jnz  .Lopt_pcm
    mov  rdi, r12
    lea  rsi, [rip + o_device]
    call streq
    test eax, eax
    jnz  .Lopt_dev
    mov  rdi, r12
    lea  rsi, [rip + o_plain]
    call streq
    test eax, eax
    jnz  .Lopt_plain
    mov  rdi, r12
    lea  rsi, [rip + o_noaudio]
    call streq
    test eax, eax
    jnz  .Lopt_noaudio
    mov  rdi, r12
    lea  rsi, [rip + o_help]
    call streq
    test eax, eax
    jnz  .Lusage
    jmp  .Lnext

.Lopt_file:
    inc  rcx
    cmp  rcx, r14
    jae  .Lusage
    mov  rax, qword ptr [r15 + rcx*8]
    mov  qword ptr [rip + g_path], rax
    mov  dword ptr [rip + g_file_set], 1
    jmp  .Lnext
.Lopt_pcm:
    inc  rcx
    cmp  rcx, r14
    jae  .Lusage
    mov  rax, qword ptr [r15 + rcx*8]
    mov  qword ptr [rip + g_pcm], rax
    mov  dword ptr [rip + g_pcm_set], 1
    jmp  .Lnext
.Lopt_dev:
    inc  rcx
    cmp  rcx, r14
    jae  .Lusage
    mov  rax, qword ptr [r15 + rcx*8]
    mov  qword ptr [rip + g_dev], rax
    jmp  .Lnext
.Lopt_fps:
    inc  rcx
    cmp  rcx, r14
    jae  .Lusage
    mov  rdi, qword ptr [r15 + rcx*8]
    call atoi
    mov  dword ptr [rip + g_fps], eax
    jmp  .Lnext
.Lopt_start:
    inc  rcx
    cmp  rcx, r14
    jae  .Lusage
    mov  rdi, qword ptr [r15 + rcx*8]
    call atoi
    mov  dword ptr [rip + g_start], eax
    jmp  .Lnext
.Lopt_limit:
    inc  rcx
    cmp  rcx, r14
    jae  .Lusage
    mov  rdi, qword ptr [r15 + rcx*8]
    call atoi
    mov  dword ptr [rip + g_limit], eax
    jmp  .Lnext
.Lopt_plain:
    mov  dword ptr [rip + g_plain], 1
    jmp  .Lnext
.Lopt_noaudio:
    mov  dword ptr [rip + g_noaudio], 1
.Lnext:
    inc  rcx
    jmp  .Lparse
.Lparse_done:

    cmp  r14, 1
    jne  .Lno_menu
    call show_menu
.Lno_menu:
    cmp  dword ptr [rip + g_file_set], 0
    jne  .Lfile_ready
    cmp  dword ptr [rip + g_fps], 60
    jb   .Lfile_ready
    lea  rax, [rip + def_frames60]
    mov  qword ptr [rip + g_path], rax
.Lfile_ready:

    # 打开并映射帧数据
    mov  eax, SYS_open
    mov  rdi, qword ptr [rip + g_path]
    xor  esi, esi
    xor  edx, edx
    syscall
    test rax, rax
    js   .Lerr_open
    mov  rbx, rax
    mov  eax, SYS_fstat
    mov  rdi, rbx
    lea  rsi, [rip + statbuf]
    syscall
    test rax, rax
    js   .Lerr_open
    mov  rsi, qword ptr [rip + statbuf + 48]
    mov  eax, SYS_mmap
    xor  edi, edi
    mov  rdx, PROT_READ
    mov  r10, MAP_PRIVATE
    mov  r8, rbx
    xor  r9d, r9d
    syscall
    cmp  rax, -4096
    ja   .Lerr_open
    mov  qword ptr [rip + g_base], rax
    mov  rbp, rax
    mov  eax, SYS_close
    mov  rdi, rbx
    syscall

    # 校验 BADP v2
    cmp  dword ptr [rbp], 0x50444142
    jne  .Lerr_fmt
    cmp  word ptr [rbp + 4], 2
    jne  .Lerr_fmt
    movzx eax, word ptr [rbp + 6]
    mov  dword ptr [rip + g_w], eax
    movzx eax, word ptr [rbp + 8]
    mov  dword ptr [rip + g_h], eax
    mov  eax, dword ptr [rbp + 10]
    mov  dword ptr [rip + g_count], eax
    mov  ecx, dword ptr [rip + g_w]
    imul ecx, dword ptr [rip + g_h]
    mov  dword ptr [rip + g_fsz], ecx

    call build_lut

    # 收敛 start/end
    mov  eax, dword ptr [rip + g_start]
    cmp  eax, dword ptr [rip + g_count]
    jb   .Lrg_start
    xor  eax, eax
.Lrg_start:
    mov  dword ptr [rip + g_start], eax
    mov  dword ptr [rip + g_cur], eax
    add  eax, dword ptr [rip + g_limit]
    mov  ecx, eax
    jc   .Lrg_big
    jmp  .Lrg_cap
.Lrg_big:
    mov  ecx, 0x7fffffff
.Lrg_cap:
    cmp  ecx, dword ptr [rip + g_count]
    jb   .Lrg_end
    mov  ecx, dword ptr [rip + g_count]
.Lrg_end:
    cmp  ecx, eax
    ja   .Lrg_ok
    mov  ecx, eax
.Lrg_ok:
    mov  dword ptr [rip + g_end], ecx

    call audio_init

    # 帧间隔
    mov  ecx, dword ptr [rip + g_fps]
    test ecx, ecx
    jz   .Lno_timer
    mov  eax, 1000000000
    xor  edx, edx
    div  ecx
    mov  dword ptr [rip + g_interval], eax
    mov  dword ptr [rip + g_interval + 4], 0
    mov  eax, SYS_clock_gettime
    mov  edi, CLOCK_MONOTONIC
    lea  rsi, [rip + ts]
    syscall
    mov  rax, qword ptr [rip + ts]
    mov  rcx, 1000000000
    imul rax, rcx
    add  rax, qword ptr [rip + ts + 8]
    mov  qword ptr [rip + g_t0], rax
.Lno_timer:

    cmp  dword ptr [rip + g_plain], 0
    jne  .Lplay
    lea  rsi, [rip + s_clear]
    mov  edx, s_clear_len
    call emit_direct

.Lplay:
    mov  eax, dword ptr [rip + g_cur]
    cmp  eax, dword ptr [rip + g_end]
    jae  .Ldone

    call audio_pump

    mov  eax, dword ptr [rip + g_cur]
    mov  ecx, dword ptr [rip + g_fsz]
    imul rax, rcx
    lea  rbx, [rbp + rax + 14]
    call render_frame

    lea  rsi, [rip + outbuf]
    mov  rdx, r12
    sub  rdx, rsi
    mov  eax, SYS_write
    mov  edi, 1
    syscall

    cmp  dword ptr [rip + g_fps], 0
    je   .Ladvance
    mov  eax, SYS_clock_gettime
    mov  edi, CLOCK_MONOTONIC
    lea  rsi, [rip + ts]
    syscall
    mov  rax, qword ptr [rip + ts]
    mov  rcx, 1000000000
    imul rax, rcx
    add  rax, qword ptr [rip + ts + 8]       # now
    mov  ecx, dword ptr [rip + g_cur]
    sub  ecx, dword ptr [rip + g_start]
    inc  ecx
    mov  rdx, qword ptr [rip + g_interval]
    imul rdx, rcx
    add  rdx, qword ptr [rip + g_t0]         # target
    sub  rdx, rax                            # 还要等多久
    jle  .Ladvance
    mov  rax, rdx
    xor  edx, edx
    mov  rcx, 1000000000
    div  rcx
    mov  qword ptr [rip + req], rax
    mov  qword ptr [rip + req + 8], rdx
    mov  eax, 35                             # nanosleep（相对）
    lea  rdi, [rip + req]
    xor  esi, esi
    syscall
.Ladvance:
    inc  dword ptr [rip + g_cur]
    jmp  .Lplay

.Ldone:
    call audio_close
    cmp  dword ptr [rip + g_plain], 0
    jne  .Lexit
    lea  rsi, [rip + s_restore]
    mov  edx, s_restore_len
    call emit_direct
.Lexit:
    mov  eax, SYS_exit
    xor  edi, edi
    syscall

.Lusage:
    lea  rsi, [rip + s_usage]
    mov  edx, s_usage_len
    call emit_direct
    mov  eax, SYS_exit
    mov  edi, 1
    syscall
.Lerr_open:
    lea  rsi, [rip + s_err_open]
    mov  edx, s_err_open_len
    call emit_direct
    mov  eax, SYS_exit
    mov  edi, 1
    syscall
.Lerr_fmt:
    lea  rsi, [rip + s_err_fmt]
    mov  edx, s_err_fmt_len
    call emit_direct
    mov  eax, SYS_exit
    mov  edi, 1
    syscall

# ---------------------------------------------------------------- 渲染一帧
# 输入 rbx = 帧起点；输出 r12 = 缓冲区末尾
render_frame:
    lea  r12, [rip + outbuf]
    mov  r13d, -1
    xor  r14d, r14d                  # y
.Lrow:
    cmp  r14d, dword ptr [rip + g_h]
    jae  .Lrow_done
    cmp  dword ptr [rip + g_plain], 0
    jne  .Lrow_plain

    mov  byte ptr [r12], 27
    mov  byte ptr [r12 + 1], '['
    add  r12, 2
    lea  eax, [r14 + 1]
    call emit_u8
    mov  byte ptr [r12], ';'
    mov  byte ptr [r12 + 1], '1'
    mov  byte ptr [r12 + 2], 'H'
    add  r12, 3

    xor  r15d, r15d                  # x
.Lcol:
    cmp  r15d, dword ptr [rip + g_w]
    jae  .Lcol_done
    movzx eax, byte ptr [rbx]
    inc  rbx

    cmp  eax, r13d
    je   .Lsame_color
    mov  r13d, eax
    mov  rcx, qword ptr [rip + esc_col]
    mov  qword ptr [r12], rcx
    add  r12, 7
    lea  rcx, [rip + lut]
    lea  rdx, [rax + rax*2]
    add  rcx, rdx
    movzx edx, byte ptr [rcx]
    mov  byte ptr [rip + scratch + 16], dl
    movzx edx, byte ptr [rcx + 1]
    mov  byte ptr [rip + scratch + 17], dl
    movzx edx, byte ptr [rcx + 2]
    mov  byte ptr [rip + scratch + 18], dl
    movzx eax, byte ptr [rip + scratch + 16]
    call emit_u8
    mov  byte ptr [r12], ';'
    inc  r12
    movzx eax, byte ptr [rip + scratch + 17]
    call emit_u8
    mov  byte ptr [r12], ';'
    inc  r12
    movzx eax, byte ptr [rip + scratch + 18]
    call emit_u8
    mov  byte ptr [r12], 'm'
    inc  r12
    mov  eax, r13d
.Lsame_color:
    shr  eax, 6
    lea  rcx, [rip + shade]
    mov  al, byte ptr [rcx + rax]
    mov  byte ptr [r12], al
    inc  r12
    inc  r15d
    jmp  .Lcol
.Lcol_done:
    inc  r14d
    jmp  .Lrow

.Lrow_plain:
    xor  r15d, r15d
.Lcol_p:
    cmp  r15d, dword ptr [rip + g_w]
    jae  .Lcol_p_done
    movzx eax, byte ptr [rbx]
    inc  rbx
    shr  eax, 6
    lea  rcx, [rip + shade]
    mov  al, byte ptr [rcx + rax]
    mov  byte ptr [r12], al
    inc  r12
    inc  r15d
    jmp  .Lcol_p
.Lcol_p_done:
    mov  byte ptr [r12], 10
    inc  r12
    inc  r14d
    jmp  .Lrow
.Lrow_done:
    ret

# ---------------------------------------------------------------- 伪彩色表
build_lut:
    xor  r8d, r8d                    # l
.Llut_l:
    cmp  r8d, 256
    jae  .Llut_done
    mov  eax, r8d
    imul eax, eax, 1000
    xor  edx, edx
    mov  ecx, 255
    div  ecx
    mov  r9d, eax                    # t = l*1000/255

    xor  r10d, r10d                  # 区间 a
.Llut_find:
    lea  eax, [r10 + 1]
    cmp  eax, 7
    jae  .Llut_last
    lea  rcx, [rip + anc_x]
    movzx edx, word ptr [rcx + rax*2]
    cmp  edx, r9d
    jae  .Llut_found
    inc  r10d
    jmp  .Llut_find
.Llut_last:
    mov  r10d, 5
.Llut_found:
    lea  rcx, [rip + anc_x]
    movzx esi, word ptr [rcx + r10*2]        # x0
    movzx edi, word ptr [rcx + r10*2 + 2]    # x1
    mov  r11d, edi
    sub  r11d, esi                           # dx
    mov  ecx, r9d
    sub  ecx, esi                            # t - x0
    mov  eax, 4096
    test r11d, r11d
    jz   .Llut_kdone
    imul ecx, ecx, 4096
    mov  eax, ecx
    xor  edx, edx
    div  r11d
.Llut_kdone:
    mov  r11d, eax                           # k

    xor  esi, esi                            # 通道 0..2
.Llut_c:
    cmp  esi, 3
    jae  .Llut_cdone
    lea  rcx, [rip + anc_rgb]
    lea  edi, [r10 + r10*2]
    add  edi, esi
    movzx eax, byte ptr [rcx + rdi]          # c0
    movzx edx, byte ptr [rcx + rdi + 3]      # c1
    sub  edx, eax
    imul edx, r11d
    sar  edx, 12
    add  eax, edx
    test eax, eax
    jns  .Llut_hi
    xor  eax, eax
.Llut_hi:
    cmp  eax, 255
    jle  .Llut_store
    mov  eax, 255
.Llut_store:
    lea  rcx, [rip + lut]
    lea  edi, [r8 + r8*2]
    add  edi, esi
    mov  byte ptr [rcx + rdi], al
    inc  esi
    jmp  .Llut_c
.Llut_cdone:
    inc  r8d
    jmp  .Llut_l
.Llut_done:
    ret

# ---------------------------------------------------------------- 工具
emit_u8:
    # eax -> 十进制追加到 r12
    lea  r10, [rip + scratch + 8]
    mov  ecx, 10
    test eax, eax
    jnz  .Ldg
    dec  r10
    mov  byte ptr [r10], '0'
    jmp  .Lcopy
.Ldg:
    xor  edx, edx
    div  ecx
    add  dl, '0'
    dec  r10
    mov  byte ptr [r10], dl
    test eax, eax
    jnz  .Ldg
.Lcopy:
    lea  r11, [rip + scratch + 8]
.Lcp:
    cmp  r10, r11
    jae  .Lcp_done
    mov  al, byte ptr [r10]
    mov  byte ptr [r12], al
    inc  r12
    inc  r10
    jmp  .Lcp
.Lcp_done:
    ret

emit_direct:
    mov  eax, SYS_write
    mov  edi, 1
    syscall
    ret

streq:
    xor  eax, eax
.Lsc:
    mov  dl, byte ptr [rdi]
    cmp  dl, byte ptr [rsi]
    jne  .Lsc_no
    test dl, dl
    je   .Lsc_yes
    inc  rdi
    inc  rsi
    jmp  .Lsc
.Lsc_yes:
    mov  eax, 1
.Lsc_no:
    ret

atoi:
    xor  eax, eax
.Latoi:
    movzx edx, byte ptr [rdi]
    sub  edx, '0'
    cmp  edx, 9
    ja   .Latoi_done
    imul eax, eax, 10
    add  eax, edx
    inc  rdi
    jmp  .Latoi
.Latoi_done:
    ret

# ---------------------------------------------------------------- 音频
audio_init:
    sub  rsp, 8
    cmp  dword ptr [rip + g_noaudio], 0
    jne  .Lai_ret

    mov  eax, SYS_open
    mov  rdi, qword ptr [rip + g_pcm]
    xor  esi, esi
    xor  edx, edx
    syscall
    test rax, rax
    js   .Lai_nopcm
    mov  rbx, rax
    mov  eax, SYS_fstat
    mov  rdi, rbx
    lea  rsi, [rip + statbuf]
    syscall
    test rax, rax
    js   .Lai_closenopcm
    mov  rsi, qword ptr [rip + statbuf + 48]
    test rsi, rsi
    jz   .Lai_closenopcm
    mov  eax, SYS_mmap
    xor  edi, edi
    mov  rdx, PROT_READ
    mov  r10, MAP_PRIVATE
    mov  r8, rbx
    xor  r9d, r9d
    syscall
    cmp  rax, -4096
    ja   .Lai_closenopcm
    mov  qword ptr [rip + g_pcmbuf], rax
    mov  qword ptr [rip + g_pcmlen], rsi
    mov  eax, SYS_close
    mov  rdi, rbx
    syscall

    lea  rdi, [rip + g_pcmhnd]
    mov  rsi, qword ptr [rip + g_dev]
    mov  edx, SND_STREAM_PLAYBACK
    xor  ecx, ecx
    call snd_pcm_open@PLT
    test eax, eax
    js   .Lai_fail

    lea  rdi, [rip + g_params]
    call snd_pcm_hw_params_malloc@PLT
    test eax, eax
    js   .Lai_fail
    mov  rdi, qword ptr [rip + g_pcmhnd]
    mov  rsi, qword ptr [rip + g_params]
    call snd_pcm_hw_params_any@PLT
    test eax, eax
    js   .Lai_fail
    mov  rdi, qword ptr [rip + g_pcmhnd]
    mov  rsi, qword ptr [rip + g_params]
    mov  edx, SND_ACCESS_RW_INTERLEAVED
    call snd_pcm_hw_params_set_access@PLT
    mov  rdi, qword ptr [rip + g_pcmhnd]
    mov  rsi, qword ptr [rip + g_params]
    mov  edx, SND_FORMAT_S16_LE
    call snd_pcm_hw_params_set_format@PLT
    mov  rdi, qword ptr [rip + g_pcmhnd]
    mov  rsi, qword ptr [rip + g_params]
    mov  edx, 1
    call snd_pcm_hw_params_set_channels@PLT
    mov  dword ptr [rip + rate], 24000
    mov  rdi, qword ptr [rip + g_pcmhnd]
    mov  rsi, qword ptr [rip + g_params]
    lea  rdx, [rip + rate]
    xor  ecx, ecx
    call snd_pcm_hw_params_set_rate_near@PLT
    mov  rdi, qword ptr [rip + g_pcmhnd]
    mov  rsi, qword ptr [rip + g_params]
    call snd_pcm_hw_params@PLT
    test eax, eax
    js   .Lai_fail
    mov  rdi, qword ptr [rip + g_params]
    call snd_pcm_hw_params_free@PLT
    mov  rdi, qword ptr [rip + g_pcmhnd]
    call snd_pcm_prepare@PLT
    test eax, eax
    js   .Lai_fail
    mov  dword ptr [rip + g_audio_on], 1

    # 从 --start 对应的音频位置开始
    mov  ecx, dword ptr [rip + g_fps]
    test ecx, ecx
    jz   .Lai_ret
    mov  eax, 24000
    xor  edx, edx
    div  ecx
    mov  ecx, dword ptr [rip + g_start]
    imul ecx, eax
    shl  ecx, 1
    mov  qword ptr [rip + g_pcmpos], rcx
.Lai_ret:
    add  rsp, 8
    ret

.Lai_nopcm:
    lea  rsi, [rip + s_nopcm]
    mov  edx, s_nopcm_len
    call emit_direct
    add  rsp, 8
    ret
.Lai_closenopcm:
    mov  eax, SYS_close
    mov  rdi, rbx
    syscall
    jmp  .Lai_nopcm
.Lai_fail:
    lea  rsi, [rip + s_alsafail]
    mov  edx, s_alsafail_len
    call emit_direct
    mov  rdi, qword ptr [rip + g_pcmhnd]
    test rdi, rdi
    jz   .Lai_ret
    call snd_pcm_close@PLT
    mov  qword ptr [rip + g_pcmhnd], 0
    add  rsp, 8
    ret

# 每帧推 24000/fps 个单声道采样（阻塞写，节奏由声卡决定）
audio_pump:
    sub  rsp, 8
    cmp  dword ptr [rip + g_audio_on], 0
    je   .Lap_ret
    mov  ecx, dword ptr [rip + g_fps]
    test ecx, ecx
    jz   .Lap_ret
    mov  eax, 24000
    xor  edx, edx
    div  ecx
    mov  r12d, eax                   # 每视频帧推 24000/fps 个采样
.Lap_loop:
    test r12d, r12d
    jz   .Lap_ret
    mov  rsi, qword ptr [rip + g_pcmbuf]
    add  rsi, qword ptr [rip + g_pcmpos]
    mov  rdi, qword ptr [rip + g_pcmhnd]
    mov  edx, r12d
    call snd_pcm_writei@PLT
    test eax, eax
    js   .Lap_err
    mov  ecx, eax
    shl  ecx, 2
    add  qword ptr [rip + g_pcmpos], rcx
    mov  rcx, qword ptr [rip + g_pcmpos]
    cmp  rcx, qword ptr [rip + g_pcmlen]
    jae  .Lap_eof
    sub  r12d, eax
    jmp  .Lap_loop
.Lap_err:
    cmp  eax, -32                    # -EPIPE 欠载
    jne  .Lap_stop
    mov  rdi, qword ptr [rip + g_pcmhnd]
    call snd_pcm_prepare@PLT
    jmp  .Lap_loop
.Lap_stop:
    mov  dword ptr [rip + g_audio_on], 0
    add  rsp, 8
    ret
.Lap_eof:
    mov  dword ptr [rip + g_audio_on], 0
.Lap_ret:
    add  rsp, 8
    ret

audio_close:
    sub  rsp, 8
    cmp  dword ptr [rip + g_audio_on], 0
    je   .Lac_ret
    mov  rdi, qword ptr [rip + g_pcmhnd]
    call snd_pcm_drain@PLT
    mov  rdi, qword ptr [rip + g_pcmhnd]
    call snd_pcm_close@PLT
    mov  dword ptr [rip + g_audio_on], 0
.Lac_ret:
    add  rsp, 8
    ret

# ------------------------------------------------------------ 交互菜单
show_menu:
    # 保存终端设置，切到原始模式：方向键逐字节到达，不用等回车
    xor  edi, edi
    mov  esi, 0x5401
    lea  rdx, [rip + menu_term]
    mov  eax, SYS_ioctl
    syscall
    lea  rsi, [rip + menu_term]
    lea  rdi, [rip + menu_raw]
    mov  ecx, 8
    rep  movsq
    and  dword ptr [rip + menu_raw + 12], -11      # 关 ICANON|ECHO
    mov  byte ptr [rip + menu_raw + 23], 1         # VMIN
    mov  byte ptr [rip + menu_raw + 22], 0         # VTIME
    xor  edi, edi
    mov  esi, 0x5402
    lea  rdx, [rip + menu_raw]
    mov  eax, SYS_ioctl
    syscall
    mov  dword ptr [rip + menu_sel], 0

.Lmenu_redraw:
    lea  rsi, [rip + s_clear]
    mov  edx, s_clear_len
    call .Lmenu_write
    lea  rsi, [rip + s_title]
    mov  edx, s_title_len
    call .Lmenu_write

    cmp  dword ptr [rip + menu_sel], 0
    jne  1f
    lea  rsi, [rip + s_mark]
    jmp  2f
1:  lea  rsi, [rip + s_blank]
2:  mov  edx, 2
    call .Lmenu_write
    lea  rsi, [rip + s_o1]
    mov  edx, s_o1_len
    call .Lmenu_write

    cmp  dword ptr [rip + menu_sel], 1
    jne  3f
    lea  rsi, [rip + s_mark]
    jmp  4f
3:  lea  rsi, [rip + s_blank]
4:  mov  edx, 2
    call .Lmenu_write
    lea  rsi, [rip + s_o2]
    mov  edx, s_o2_len
    call .Lmenu_write

    cmp  dword ptr [rip + menu_sel], 2
    jne  5f
    lea  rsi, [rip + s_mark]
    jmp  6f
5:  lea  rsi, [rip + s_blank]
6:  mov  edx, 2
    call .Lmenu_write
    lea  rsi, [rip + s_o3]
    mov  edx, s_o3_len
    call .Lmenu_write

.Lmenu_read:
    xor  eax, eax
    xor  edi, edi
    lea  rsi, [rip + menu_key]
    mov  edx, 1
    syscall
    cmp  rax, 1
    jne  .Lmenu_quit
    mov  al, byte ptr [rip + menu_key]
    cmp  al, 27
    je   .Lmenu_esc
    cmp  al, 13
    je   .Lmenu_enter
    cmp  al, 10
    je   .Lmenu_enter
    cmp  al, '1'
    je   .Lmenu_30
    cmp  al, '2'
    je   .Lmenu_60
    cmp  al, '3'
    je   .Lmenu_quit
    cmp  al, 'q'
    je   .Lmenu_quit
    jmp  .Lmenu_read

.Lmenu_esc:
    xor  eax, eax
    xor  edi, edi
    lea  rsi, [rip + menu_key + 1]
    mov  edx, 1
    syscall
    cmp  rax, 1
    jne  .Lmenu_quit
    cmp  byte ptr [rip + menu_key + 1], '['
    jne  .Lmenu_read
    xor  eax, eax
    xor  edi, edi
    lea  rsi, [rip + menu_key + 2]
    mov  edx, 1
    syscall
    cmp  rax, 1
    jne  .Lmenu_quit
    mov  al, byte ptr [rip + menu_key + 2]
    cmp  al, 'A'
    je   .Lmenu_up
    cmp  al, 'B'
    je   .Lmenu_down
    jmp  .Lmenu_read

.Lmenu_up:
    dec  dword ptr [rip + menu_sel]
    jns  .Lmenu_redraw
    mov  dword ptr [rip + menu_sel], 2
    jmp  .Lmenu_redraw

.Lmenu_down:
    inc  dword ptr [rip + menu_sel]
    cmp  dword ptr [rip + menu_sel], 3
    jb   .Lmenu_redraw
    mov  dword ptr [rip + menu_sel], 0
    jmp  .Lmenu_redraw

.Lmenu_enter:
    mov  eax, dword ptr [rip + menu_sel]
    test eax, eax
    jz   .Lmenu_30
    cmp  eax, 1
    je   .Lmenu_60
    jmp  .Lmenu_quit

.Lmenu_30:
    mov  dword ptr [rip + g_fps], 30
    jmp  .Lmenu_restore_ret
.Lmenu_60:
    mov  dword ptr [rip + g_fps], 60
    jmp  .Lmenu_restore_ret

.Lmenu_quit:
    call .Lmenu_restore
    mov  eax, SYS_exit
    xor  edi, edi
    syscall

.Lmenu_restore_ret:
    call .Lmenu_restore
    ret

.Lmenu_restore:
    xor  edi, edi
    mov  esi, 0x5402
    lea  rdx, [rip + menu_term]
    mov  eax, SYS_ioctl
    syscall
    ret

.Lmenu_write:
    mov  eax, SYS_write
    mov  edi, 1
    syscall
    ret
