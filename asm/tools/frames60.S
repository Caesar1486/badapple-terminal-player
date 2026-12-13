# frames60 — 把 BADP v2 帧文件每帧复制一份，生成 60fps 副本（Linux x86_64）
# 用法: frames60 [输入] [输出]，默认 data/frames.bin -> data/frames60.bin
# 退出码: 0 成功；非 0 为参数、IO 或格式错误
    .text
    .globl _start
_start:
    movq  (%rsp), %rax
    leaq  d_in(%rip), %rdi
    cmpq  $2, %rax
    jl    1f
    movq  16(%rsp), %rdi
1:  movq  %rdi, %r12
    xorl  %esi, %esi
    movl  $2, %eax              # open(in, O_RDONLY)
    syscall
    testl %eax, %eax
    js    bad
    movl  %eax, %ebx
    xorq  %r13, %r13            # 已读字节
2:  movl  %ebx, %edi
    leaq  inbuf(%rip), %rsi
    addq  %r13, %rsi
    movl  $1048576, %edx
    xorl  %eax, %eax            # read
    syscall
    testq %rax, %rax
    jle   3f
    addq  %rax, %r13
    jmp   2b
3:  movl  %ebx, %edi
    movl  $3, %eax              # close
    syscall
    leaq  inbuf(%rip), %rsi
    cmpl  $0x50444142, (%rsi)   # "BADP"
    jne   bad
    movzwl 6(%rsi), %eax        # w
    movzwl 8(%rsi), %ecx        # h
    imull %ecx, %eax
    testl %eax, %eax
    jle   bad
    movl  %eax, %r14d           # 每帧字节
    movl  10(%rsi), %r15d       # 帧数
    testl %r15d, %r15d
    jle   bad

    leaq  outbuf(%rip), %rdi
    movq  (%rsi), %rax
    movq  %rax, (%rdi)
    movl  8(%rsi), %eax
    movl  %eax, 8(%rdi)         # 头 14 字节原样搬
    movl  %r15d, %eax
    shll  $1, %eax
    movl  %eax, 10(%rdi)        # 帧数翻倍
    leaq  14(%rdi), %rbp        # 输出游标
    leaq  14(%rsi), %r12        # 输入游标
    movl  %r15d, %ecx
4:  pushq %rcx
    movq  %rbp, %rdi
    movq  %r12, %rsi
    movl  %r14d, %ecx
    rep movsb
    movq  %r12, %rsi
    movl  %r14d, %ecx
    rep movsb
    movl  %r14d, %eax
    addq  %rax, %rbp
    addq  %rax, %rbp
    addq  %rax, %r12
    popq  %rcx
    decl  %ecx
    jnz   4b

    movq  (%rsp), %rax
    leaq  d_out(%rip), %rdi
    cmpq  $3, %rax
    jl    5f
    movq  24(%rsp), %rdi
5:  movq  %rdi, %r12
    movl  $577, %esi            # O_WRONLY|O_CREAT|O_TRUNC
    movl  $2, %eax
    movl  $438, %edx            # 0666
    syscall
    testl %eax, %eax
    js    bad
    movl  %eax, %ebx
    movl  %ebx, %edi
    leaq  outbuf(%rip), %rsi
    movl  %r15d, %edx
    shll  $1, %edx
    movl  %r14d, %eax
    imull %edx, %eax
    addl  $14, %eax
    movl  %eax, %edx
    movl  $1, %eax              # write(outfd, outbuf, 14+2*n*fs)
    syscall
    movq  %rax, %r13
    movl  %ebx, %edi
    movl  $3, %eax              # close(out)
    syscall
    testq %r13, %r13
    js    bad
    xorl  %edi, %edi
    movl  $60, %eax
    syscall
bad:
    movl  $1, %edi
    movl  $60, %eax
    syscall

    .section .rodata
d_in:  .asciz "data/frames.bin"
d_out: .asciz "data/frames60.bin"
    .bss
    .align 64
inbuf:  .skip 41943040
outbuf: .skip 83886080
