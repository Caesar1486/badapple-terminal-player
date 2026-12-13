# frames_pack — 裸灰度帧序列打包成 BADP v2（Linux x86_64）
# 用法: frames_pack <裸灰度> <输出> <宽> <高> <帧数>
# 例: ffmpeg ... -f rawvideo -pix_fmt gray - | frames_pack /dev/stdin data/frames.bin 80 30 6572
# 退出码: 0 成功；非 0 为参数、IO 或格式错误
    .text
    .globl _start
_start:
    movq  (%rsp), %rax          # argc
    cmpq  $6, %rax
    jl    usage
    # 打开输入
    movq  16(%rsp), %rdi
    xorl  %esi, %esi
    movl  $2, %eax
    syscall
    testl %eax, %eax
    js    bad
    movl  %eax, %ebx
    xorq  %r13, %r13
1:  movl  %ebx, %edi
    leaq  inbuf(%rip), %rsi
    addq  %r13, %rsi
    movl  $1048576, %edx
    xorl  %eax, %eax
    syscall
    testq %rax, %rax
    jle   2f
    addq  %rax, %r13
    jmp   1b
2:  movl  %ebx, %edi
    movl  $3, %eax
    syscall

    # 解析 宽 高 帧数（十进制）
    movq  32(%rsp), %rdi
    call  atoi
    movl  %eax, %r14d           # w
    movq  40(%rsp), %rdi
    call  atoi
    movl  %eax, %r15d           # h
    movq  48(%rsp), %rdi
    call  atoi
    movl  %eax, %ebp            # n

    # 头
    leaq  outbuf(%rip), %rdi
    movl  $0x50444142, (%rdi)   # "BADP"
    movw  $2, 4(%rdi)
    movw  %r14w, 6(%rdi)
    movw  %r15w, 8(%rdi)
    movl  %ebp, 10(%rdi)
    # 体：输入原样搬 w*h*n
    leaq  14(%rdi), %rdx
    movq  %rdx, %rdi
    leaq  inbuf(%rip), %rsi
    movl  %r14d, %ecx
    imull %r15d, %ecx
    imull %ebp, %ecx
    testl %ecx, %ecx
    jle   bad
    movl  %ecx, %r13d
    rep movsb

    # 输出
    movq  24(%rsp), %rdi
    movl  $577, %esi
    movl  $2, %eax
    movl  $438, %edx
    syscall
    testl %eax, %eax
    js    bad
    movl  %eax, %ebx
    movl  %ebx, %edi
    leaq  outbuf(%rip), %rsi
    movl  %r13d, %edx
    addl  $14, %edx
    movl  $1, %eax
    syscall
    testq %rax, %rax
    js    bad
    movl  %ebx, %edi
    movl  $3, %eax
    syscall
    xorl  %edi, %edi
    movl  $60, %eax
    syscall

atoi:                            # rdi -> 十进制串，返回 eax
    xorl  %eax, %eax
    xorl  %ecx, %ecx
3:  movzbl (%rdi), %ecx
    cmpb  $'0', %cl
    jb    4f
    cmpb  $'9', %cl
    ja    4f
    imull $10, %eax, %eax
    subl  $'0', %ecx
    addl  %ecx, %eax
    incq  %rdi
    jmp   3b
4:  ret

usage:
bad:
    movl  $1, %edi
    movl  $60, %eax
    syscall

    .bss
    .align 64
inbuf:  .skip 20971520
outbuf: .skip 20971536
