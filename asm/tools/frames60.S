# frames60 — 把 BADP v2 帧文件每帧复制一份，生成 60fps 副本（Linux x86_64）
# 用法: frames60 [输入] [输出]，默认 data/frames.bin -> data/frames60.bin
# 退出码: 0 成功；非 0 为参数、IO 或格式错误
# 输入输出缓冲按文件大小映射，不设固定上限
    .text
    .globl _start
_start:
    movq  (%rsp), %rax
    leaq  d_in(%rip), %rdi
    cmpq  $2, %rax
    jl    1f
    movq  16(%rsp), %rdi
1:  call  open_size             # -> rax=fd, rdx=size
    testq %rax, %rax
    js    bad
    movl  %eax, %ebx
    movq  %rdx, %r13            # 文件大小
    testq %r13, %r13
    jz    bad
    movq  %r13, %rdi
    call  map_anon              # -> rax=ptr
    testq %rax, %rax
    js    bad
    movq  %rax, %r12            # 输入缓冲
2:  xorq  %r8, %r8
3:  cmpq  %r13, %r8
    jae   5f
    movl  %ebx, %edi
    leaq  (%r12,%r8), %rsi
    movq  %r13, %rdx
    subq  %r8, %rdx
    cmpq  $1048576, %rdx
    jbe   4f
    movq  $1048576, %rdx
4:  xorl  %eax, %eax            # read
    syscall
    testq %rax, %rax
    jle   5f
    addq  %rax, %r8
    jmp   3b
5:  movl  %ebx, %edi
    movl  $3, %eax              # close
    syscall

    cmpl  $0x50444142, (%r12)   # "BADP"
    jne   bad
    movzwl 6(%r12), %eax
    movzwl 8(%r12), %ecx
    imull %ecx, %eax
    testl %eax, %eax
    jle   bad
    movl  %eax, %r14d           # 每帧字节
    movl  10(%r12), %r15d       # 帧数
    testl %r15d, %r15d
    jle   bad
    movl  %r15d, %eax
    shll  $1, %eax              # 2n
    imull %r14d, %eax
    movl  %eax, %eax
    addq  $14, %rax
    movq  %rax, %r13            # 输出字节数
    movq  %r13, %rdi
    call  map_anon
    testq %rax, %rax
    js    bad
    movq  %rax, %rdi            # 输出缓冲

    movq  (%r12), %rax
    movq  %rax, (%rdi)
    movl  8(%r12), %eax
    movl  %eax, 8(%rdi)         # 头 14 字节原样搬
    movl  %r15d, %eax
    shll  $1, %eax
    movl  %eax, 10(%rdi)        # 帧数翻倍
    movq  %rdi, %rbp            # 输出游标
    addq  $14, %rbp
    addq  $14, %r12             # 输入游标
    movl  %r15d, %ecx
6:  pushq %rcx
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
    jnz   6b

    movq  (%rsp), %rax
    leaq  d_out(%rip), %rdi
    cmpq  $3, %rax
    jl    7f
    movq  24(%rsp), %rdi
7:  movl  $577, %esi            # O_WRONLY|O_CREAT|O_TRUNC
    movl  $2, %eax
    movl  $438, %edx            # 0666
    syscall
    testl %eax, %eax
    js    bad
    movl  %eax, %ebx
    movq  %rbp, %rsi
    subq  %r13, %rsi            # 输出起点 = 末尾游标 - 总长
    movl  %ebx, %edi
    movq  %r13, %rdx
    movl  $1, %eax              # write
    syscall
    movq  %rax, %r8
    movl  %ebx, %edi
    movl  $3, %eax
    syscall
    testq %r8, %r8
    js    bad
    xorl  %edi, %edi
    movl  $60, %eax
    syscall
bad:
    movl  $1, %edi
    movl  $60, %eax
    syscall

# rdi=路径 -> rax=fd（失败 -1），rdx=大小
open_size:
    pushq %rbx
    xorl  %esi, %esi
    movl  $2, %eax
    syscall
    testl %eax, %eax
    js    os_fail
    movl  %eax, %ebx
    subq  $160, %rsp
    movl  %ebx, %edi
    movq  %rsp, %rsi
    movl  $5, %eax              # fstat
    syscall
    testl %eax, %eax
    js    os_fstat_fail
    movq  48(%rsp), %rdx        # st_size
    addq  $160, %rsp
    movl  %ebx, %eax
    popq  %rbx
    ret
os_fstat_fail:
    addq  $160, %rsp
    movl  %ebx, %edi
    movl  $3, %eax
    syscall
os_fail:
    movq  $-1, %rax
    popq  %rbx
    ret

# rdi=字节数 -> rax=指针（失败为负数）
map_anon:
    movq  %rdi, %rsi
    xorl  %edi, %edi
    movl  $3, %edx              # PROT_READ|PROT_WRITE
    movl  $0x22, %r10d          # MAP_PRIVATE|MAP_ANONYMOUS
    movq  $-1, %r8
    xorl  %r9d, %r9d
    movl  $9, %eax              # mmap
    syscall
    ret

    .section .rodata
d_in:  .asciz "data/frames.bin"
d_out: .asciz "data/frames60.bin"
