# frames_pack — 裸灰度 -> BADP v2（Windows x64）
# 用法: frames_pack.exe <裸灰度> <输出> <宽> <高> <帧数>
    .text
    .globl main
main:
    push %rbp
    mov  %rsp, %rbp
    sub  $0x80, %rsp
    mov  %rcx, -8(%rbp)
    mov  %rdx, -16(%rbp)
    cmpq $6, -8(%rbp)
    jl   bad
    lea  inbuf(%rip), %rcx
    call set_buf
    mov  -16(%rbp), %rax
    mov  8(%rax), %rcx
    call read_all
    test %rax, %rax
    jz   bad
    mov  %rax, -24(%rbp)          # 输入长度
    mov  %rdx, -32(%rbp)          # 输入缓冲

    mov  -16(%rbp), %rax
    mov  24(%rax), %rcx
    call atoi
    mov  %eax, -40(%rbp)          # 宽
    mov  -16(%rbp), %rax
    mov  32(%rax), %rcx
    call atoi
    mov  %eax, -44(%rbp)          # 高
    mov  -16(%rbp), %rax
    mov  40(%rax), %rcx
    call atoi
    mov  %eax, -48(%rbp)          # 帧数

    mov  -40(%rbp), %eax
    imul -44(%rbp), %eax
    imul -48(%rbp), %eax
    test %eax, %eax
    jz   bad
    mov  %eax, %ecx
    cmp  -24(%rbp), %rcx
    ja   shortmsg                # 输入不足直接报错

    lea  outbuf(%rip), %rdi
    movl $0x50444142, (%rdi)
    movw $2, 4(%rdi)
    mov  -40(%rbp), %eax
    mov  %ax, 6(%rdi)
    mov  -44(%rbp), %eax
    mov  %ax, 8(%rdi)
    mov  -48(%rbp), %eax
    mov  %eax, 10(%rdi)
    add  $14, %rdi
    mov  -32(%rbp), %rsi
    mov  -40(%rbp), %eax
    imul -44(%rbp), %eax
    imul -48(%rbp), %eax
    mov  %eax, %ecx
    rep movsb

    mov  -16(%rbp), %rax
    mov  16(%rax), %rcx
    lea  outbuf(%rip), %rdx
    mov  -40(%rbp), %r8d
    imul -44(%rbp), %r8d
    imul -48(%rbp), %r8d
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
    mov  $1, %eax
    leave
    ret
bad:
    lea  msg(%rip), %rcx
    call err_out
    mov  $1, %eax
    leave
    ret

    .include "common.inc"

    .section .rodata
msg:       .asciz "frames_pack: 参数或读写失败\n"
msg_short: .asciz "frames_pack: 输入字节不足，宽高帧数对不上\n"
    .bss
    .balign 4096
inbuf:   .skip 41943040
outbuf:  .skip 41943056
curaddr: .skip 8
