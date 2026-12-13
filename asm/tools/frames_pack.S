# frames_pack — 裸灰度帧序列打包成 BADP v2（Linux x86_64）
# 用法: frames_pack <裸灰度> <输出> <宽> <高> <帧数>
# 例: ffmpeg ... -f rawvideo -pix_fmt gray - | frames_pack /dev/stdin data/frames.bin 80 30 6572
# 退出码: 0 成功；非 0 为参数、IO 或格式错误
# 输入输出缓冲按实际大小映射，不设固定上限
    .text
    .globl _start
_start:
    movq  (%rsp), %rax
    cmpq  $6, %rax
    jl    bad
    movq  16(%rsp), %rdi
    call  open_size             # rax=fd, rdx=size
    testq %rax, %rax
    js    bad
    movl  %eax, %ebx
    movq  %rdx, %r13            # 文件大小
    testq %r13, %r13
    jz    bad
    movq  %r13, %rdi
    call  map_anon
    testq %rax, %rax
    js    bad
    movq  %rax, %r12            # 输入缓冲
    xorq  %r8, %r8
1:  cmpq  %r13, %r8
    jae   3f
    movl  %ebx, %edi
    leaq  (%r12,%r8), %rsi
    movq  %r13, %rdx
    subq  %r8, %rdx
    cmpq  $1048576, %rdx
    jbe   2f
    movq  $1048576, %rdx
2:  xorl  %eax, %eax            # read
    syscall
    testq %rax, %rax
    jle   3f
    addq  %rax, %r8
    jmp   1b
3:  movl  %ebx, %edi
    movl  $3, %eax              # close
    syscall

    movq  32(%rsp), %rdi
    call  atoi
    movl  %eax, %r14d           # w
    movq  40(%rsp), %rdi
    call  atoi
    movl  %eax, %r15d           # h
    movq  48(%rsp), %rdi
    call  atoi
    movl  %eax, %ebp            # n

    movl  %r14d, %ecx
    imull %r15d, %ecx
    imull %ebp, %ecx
    testl %ecx, %ecx
    jle   bad
    movl  %ecx, %r11d           # 体长度
    movl  %r11d, %eax
    addq  $14, %rax
    movq  %rax, %r13            # 输出字节数
    movq  %r13, %rdi
    call  map_anon
    testq %rax, %rax
    js    bad
    movq  %rax, %rdi            # 输出缓冲
    movq  %rax, %r9             # 输出起点

    movl  $0x50444142, (%rdi)   # "BADP"
    movw  $2, 4(%rdi)
    movw  %r14w, 6(%rdi)
    movw  %r15w, 8(%rdi)
    movl  %ebp, 10(%rdi)
    leaq  14(%rdi), %rdx
    movq  %rdx, %rdi
    movq  %r12, %rsi
    movl  %r14d, %ecx
    imull %r15d, %ecx
    imull %ebp, %ecx
    cld
    rep movsb

    movq  24(%rsp), %rdi
    movl  $577, %esi
    movl  $2, %eax
    movl  $438, %edx
    syscall
    testl %eax, %eax
    js    bad
    movl  %eax, %ebx
    movl  %ebx, %edi
    movq  %r9, %rsi
    movl  %r13d, %edx
    movl  $1, %eax              # write
    syscall
    testq %rax, %rax
    js    bad
    movl  %ebx, %edi
    movl  $3, %eax
    syscall
    xorl  %edi, %edi
    movl  $60, %eax
    syscall

bad:
    movl  $1, %edi
    movl  $60, %eax
    syscall

atoi:                            # rdi -> 十进制串，返回 eax
    xorl  %eax, %eax
    xorl  %ecx, %ecx
5:  movzbl (%rdi), %ecx
    cmpb  $'0', %cl
    jb    6f
    cmpb  $'9', %cl
    ja    6f
    imull $10, %eax, %eax
    subl  $'0', %ecx
    addl  %ecx, %eax
    incq  %rdi
    jmp   5b
6:  ret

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
