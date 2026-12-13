# frames_check — 播放器 --plain 文本 与 BADP 帧数据逐字符对照，行尾空格忽略。
# 用法: frames_check <输出.txt> <帧文件> <起始帧> <帧数>
    .text
    .globl _start
_start:
    movq  (%rsp), %rax
    cmpq  $5, %rax
    jl    fail
    movq  16(%rsp), %r8
    movq  24(%rsp), %r9
    movq  32(%rsp), %r10
    movq  40(%rsp), %r11
    subq  $64, %rsp
    movq  %r10, %rdi
    call  atoi
    movslq %eax, %rax
    movq  %rax, 0(%rsp)
    movq  %r11, %rdi
    call  atoi
    movslq %eax, %rax
    movq  %rax, 8(%rsp)

    # 读文本 -> txtbuf
    movq  %r8, %rdi
    xorl  %esi, %esi
    movl  $2, %eax
    syscall
    testl %eax, %eax
    js    fail
    movl  %eax, %ebx
    xorq  %r13, %r13
1:  movl  %ebx, %edi
    leaq  txtbuf(%rip), %rsi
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
    leaq  txtbuf(%rip), %r13

    # 读帧 -> frbuf
    movq  %r9, %rdi
    xorl  %esi, %esi
    movl  $2, %eax
    syscall
    testl %eax, %eax
    js    fail
    movl  %eax, %ebx
    xorq  %r12, %r12
3:  movl  %ebx, %edi
    leaq  frbuf(%rip), %rsi
    addq  %r12, %rsi
    movl  $1048576, %edx
    xorl  %eax, %eax
    syscall
    testq %rax, %rax
    jle   4f
    addq  %rax, %r12
    jmp   3b
4:  movl  %ebx, %edi
    movl  $3, %eax
    syscall
    leaq  frbuf(%rip), %r12
    cmpl  $0x50444142, (%r12)
    jne   fail
    movzwl 6(%r12), %r14d      # w
    movzwl 8(%r12), %r15d      # h
    movl  %r14d, %eax
    imull %r15d, %eax
    movl  %eax, 16(%rsp)       # w*h
    movq  0(%rsp), %rcx
    imull %eax, %ecx
    leaq  14(%r12,%rcx), %r12

frame_loop:
    cmpq  $0, 8(%rsp)
    je    done
    xorl  %r10d, %r10d         # y
row_loop:
    cmpl  %r15d, %r10d
    jae   frame_end
    leaq  ebuf(%rip), %rdi
    movl  %r10d, %eax
    imull %r14d, %eax
    cltq
    leaq  (%r12,%rax), %rsi
    leaq  chars(%rip), %rbp
    xorl  %ecx, %ecx
gen:
    cmpl  %r14d, %ecx
    jae   gen_done
    movzbl (%rsi,%rcx), %eax
    shrl  $6, %eax
    movzbl (%rbp,%rax), %eax
    movb  %al, (%rdi,%rcx)
    incl  %ecx
    jmp   gen
gen_done:
    movl  %r14d, %eax
etrim:
    testl %eax, %eax
    jz    eready
    cmpb  $' ', -1(%rdi,%rax)
    jne   eready
    decl  %eax
    jmp   etrim
eready:
    movl  %eax, %r8d           # 期望长度

    movq  %r13, %rsi           # 实际行
    xorl  %edx, %edx
as_scan:
    movzbl (%rsi,%rdx), %eax
    cmpb  $'\n', %al
    je    as_end
    testb %al, %al
    jz    as_end
    incl  %edx
    jmp   as_scan
as_end:
    movl  %edx, %r9d           # 整行长度（含尾空格）
    movl  %edx, %eax
atrim:
    testl %eax, %eax
    jz    aready
    cmpb  $' ', -1(%rsi,%rax)
    jne   aready
    decl  %eax
    jmp   atrim
aready:
    cmpl  %r8d, %eax
    jne   fail
    xorl  %ecx, %ecx
cmpl:
    cmpl  %r8d, %ecx
    jae   cmok
    movzbl (%rdi,%rcx), %eax
    cmpb  %al, (%rsi,%rcx)
    jne   fail
    incl  %ecx
    jmp   cmpl
cmok:
    movl  %r9d, %eax
    leaq  1(%rsi,%rax), %r13
    incl  %r10d
    jmp   row_loop
frame_end:
    movl  16(%rsp), %eax
    cltq
    addq  %rax, %r12
    decq  8(%rsp)
    jmp   frame_loop

done:
    leaq  msg_ok(%rip), %rsi
    movl  $3, %edx
    movl  $1, %edi
    movl  $1, %eax
    syscall
    xorl  %edi, %edi
    movl  $60, %eax
    syscall
atoi:
    xorl  %eax, %eax
    xorl  %ecx, %ecx
a1: movzbl (%rdi), %ecx
    cmpb  $'0', %cl
    jb    a2
    cmpb  $'9', %cl
    ja    a2
    imull $10, %eax, %eax
    subl  $'0', %ecx
    addl  %ecx, %eax
    incq  %rdi
    jmp   a1
a2: ret

fail:
    leaq  msg_bad(%rip), %rsi
    movl  $5, %edx
    movl  $1, %edi
    movl  $1, %eax
    syscall
    movl  $1, %edi
    movl  $60, %eax
    syscall

    .section .rodata
chars:  .ascii " .*#"
msg_ok: .ascii "OK\n"
msg_bad:.ascii "FAIL\n"
    .bss
    .align 64
txtbuf: .skip 41943040
frbuf:  .skip 20971520
ebuf:   .skip 4096
