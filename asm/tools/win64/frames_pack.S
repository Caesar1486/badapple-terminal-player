# frames_pack — 裸灰度帧序列打包成 BADP v2（Windows x64）
# 用法: frames_pack.exe <裸灰度> <输出> <宽> <高> <帧数>
# 退出码: 0 成功；非 0 为参数、IO 或格式错误
    .text
    .globl tool_main
tool_main:
    push %rbp
    mov  %rsp, %rbp
    sub  $0x80, %rsp
    mov  argc(%rip), %eax
    cmp  $6, %eax
    jl   bad
    mov  argvtab+8(%rip), %rcx
    mov  %rcx, -40(%rbp)
    mov  -40(%rbp), %rcx
    call read_all
    test %rax, %rax
    jz   bad
    mov  %rax, -24(%rbp)
    mov  %rdx, -32(%rbp)

    mov  argvtab+24(%rip), %rcx
    call atoi
    mov  %eax, -44(%rbp)       # 宽
    mov  argvtab+32(%rip), %rcx
    call atoi
    mov  %eax, -48(%rbp)       # 高
    mov  argvtab+40(%rip), %rcx
    call atoi
    mov  %eax, -52(%rbp)       # 帧数

    mov  -44(%rbp), %eax
    imul -48(%rbp), %eax
    imul -52(%rbp), %eax
    test %eax, %eax
    jz   bad
    mov  %eax, %ecx
    cmp  -24(%rbp), %rcx
    ja   shortmsg

    mov  -44(%rbp), %eax
    imul -48(%rbp), %eax
    imul -52(%rbp), %eax
    add  $14, %eax
    movslq %eax, %rcx
    call alloc
    test %rax, %rax
    jz   bad
    mov  %rax, %rdi
    mov  %rax, -56(%rbp)
    movl $0x50444142, (%rdi)
    movw $2, 4(%rdi)
    mov  -44(%rbp), %eax
    mov  %ax, 6(%rdi)
    mov  -48(%rbp), %eax
    mov  %ax, 8(%rdi)
    mov  -52(%rbp), %eax
    mov  %eax, 10(%rdi)
    add  $14, %rdi
    mov  -32(%rbp), %rsi
    mov  -44(%rbp), %eax
    imul -48(%rbp), %eax
    imul -52(%rbp), %eax
    mov  %eax, %ecx
    cld
    rep movsb

    mov  argvtab+16(%rip), %rcx
    mov  -56(%rbp), %rdx
    mov  -44(%rbp), %r8d
    imul -48(%rbp), %r8d
    imul -52(%rbp), %r8d
    add  $14, %r8
    call write_all
    test %eax, %eax
    jz   bad
    xor  %eax, %eax
    leave
    ret
shortmsg:
    lea  msg_short(%rip), %rcx
    call err_out
    mov  $6, %eax
    leave
    ret
bad:
    lea  msg(%rip), %rcx
    call err_out
    mov  $3, %eax
    leave
    ret

    .include "entry.inc"

    .section .rodata
msg:       .asciz "frames_pack: 参数或读写失败\n"
msg_short: .asciz "frames_pack: 输入字节不足，宽高帧数对不上\n"
    .bss
    .balign 8
