# frames_check — 播放器 --plain 文本 与 BADP 帧逐字符对照，行尾空格忽略（Windows x64）
# 用法: frames_check.exe <输出.txt> <帧文件> <起始帧> <帧数>
    .text
    .globl tool_main
tool_main:
    push %rbp
    mov  %rsp, %rbp
    sub  $0x90, %rsp
    mov  argc(%rip), %eax
    cmp  $5, %eax
    jl   fail

    lea  mk_A(%rip), %rcx
    call err_out
    mov  argvtab+8(%rip), %rcx
    mov  %rcx, -8(%rbp)
    lea  txtbuf(%rip), %rcx
    call set_buf
    mov  -8(%rbp), %rcx
    call read_all
    test %rax, %rax
    jz   fail
    mov  %rdx, -16(%rbp)       # 文本缓冲

    lea  mk_B(%rip), %rcx
    call err_out
    mov  argvtab+16(%rip), %rcx
    mov  %rcx, -8(%rbp)
    lea  frbuf(%rip), %rcx
    call set_buf
    mov  -8(%rbp), %rcx
    call read_all
    test %rax, %rax
    jz   fail
    mov  %rdx, -24(%rbp)

    mov  (%rdx), %eax
    cmp  $0x50444142, %eax
    jne  fail
    movzwl 6(%rdx), %eax
    mov  %eax, -28(%rbp)       # 宽
    movzwl 8(%rdx), %eax
    mov  %eax, -32(%rbp)       # 高
    imul -32(%rbp), %eax
    mov  %eax, -36(%rbp)       # 每帧字节

    lea  mk_C(%rip), %rcx
    call err_out
    mov  argvtab+24(%rip), %rcx
    call atoi
    mov  %eax, -40(%rbp)       # 起始帧
    mov  argvtab+32(%rip), %rcx
    call atoi
    mov  %eax, -44(%rbp)       # 帧数
    test %eax, %eax
    jz   fail

    mov  -24(%rbp), %rax
    add  $14, %rax
    mov  -40(%rbp), %ecx
    imul -36(%rbp), %ecx
    add  %rcx, %rax
    mov  %rax, -56(%rbp)       # 当前帧
    mov  -16(%rbp), %rax
    mov  %rax, -64(%rbp)       # 文本游标

    lea  mk_D(%rip), %rcx
    call err_out
frame_loop:
    cmpl $0, -44(%rbp)
    je   done
    movl $0, -72(%rbp)         # y
row_loop:
    mov  -72(%rbp), %eax
    cmp  -32(%rbp), %eax
    jge  frame_end

    mov  -56(%rbp), %rsi
    mov  -72(%rbp), %eax
    imul -28(%rbp), %eax
    add  %rax, %rsi
    lea  mk_E(%rip), %rcx
    call err_out
    lea  ebuf(%rip), %rdi
    lea  chars(%rip), %r9
    xor  %ecx, %ecx
gen:
    cmp  -28(%rbp), %ecx
    jge  gen_done
    movzbl (%rsi,%rcx), %eax
    shr  $6, %eax
    movzbl (%r9,%rax), %eax
    mov  %al, (%rdi,%rcx)
    inc  %rcx
    jmp  gen
gen_done:
    mov  -28(%rbp), %rax
etrim:
    test %eax, %eax
    jz   eready
    cmpb $' ', -1(%rdi,%rax)
    jne  eready
    dec  %eax
    jmp  etrim
eready:
    mov  %eax, -76(%rbp)       # 期望宽

    lea  mk_F(%rip), %rcx
    call err_out
    mov  -64(%rbp), %rsi
    xor  %edx, %edx
as_scan:
    movzbl (%rsi,%rdx), %eax
    test %al, %al
    jz   as_end
    cmp  $10, %al
    je   as_end
    cmp  $13, %al
    je   as_end
    inc  %rdx
    jmp  as_scan
as_end:
    mov  %edx, %eax
atrim:
    test %eax, %eax
    jz   aready
    cmpb $' ', -1(%rsi,%rax)
    jne  aready
    dec  %eax
    jmp  atrim
aready:
    mov  %eax, -80(%rbp)       # 实际宽
    cmp  %eax, -76(%rbp)
    jne  fail
    mov  -76(%rbp), %ecx
    xor  %r8d, %r8d
cmp_loop:
    cmp  %ecx, %r8d
    jge  cmp_ok
    movzbl (%rdi,%r8), %eax
    movzbl (%rsi,%r8), %r9d
    cmp  %r9d, %eax
    jne  fail
    inc  %r8
    jmp  cmp_loop
    lea  mk_G(%rip), %rcx
    call err_out
cmp_ok:
    mov  -80(%rbp), %rax
    add  %rsi, %rax
    movzbl (%rax), %r9d
    test %r9d, %r9d
    jz   no_adv
    inc  %rax
no_adv:
    mov  %rax, -64(%rbp)
    incl -72(%rbp)
    jmp  row_loop
frame_end:
    mov  -36(%rbp), %eax
    add  %rax, -56(%rbp)
    decl -44(%rbp)
    jmp  frame_loop

done:
    lea  msg_ok(%rip), %rcx
    call err_out
    xor  %eax, %eax
    leave
    ret
fail:
    lea  msg_bad(%rip), %rcx
    call err_out
    mov  $1, %eax
    leave
    ret

    .include "entry.inc"

    .section .rodata
chars:  .ascii " .*#"
msg_ok: .asciz "OK\n"
msg_bad:.asciz "FAIL\n"
mk_A: .asciz "A\n"
mk_B: .asciz "B\n"
mk_C: .asciz "C\n"
mk_D: .asciz "D\n"
mk_E: .asciz "E\n"
mk_F: .asciz "F\n"
mk_G: .asciz "G\n"
    .bss
    .balign 4096
txtbuf: .skip 41943040
frbuf:  .skip 41943040
ebuf:   .skip 4096
