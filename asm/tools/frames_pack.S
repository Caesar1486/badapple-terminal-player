    .text
    .globl _start
_start:
    movq  (%rsp), %rax
    cmpq  $6, %rax
    jl    bad
    movq  16(%rsp), %rdi
    call  open_size
    testq %rax, %rax
    js    bad
    movl  %eax, %ebx
    movq  %rdx, %r13
    testq %r13, %r13
    jz    bad
    movq  %r13, %rdi
    call  map_anon
    testq %rax, %rax
    js    bad
    movq  %rax, %r12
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
2:  xorl  %eax, %eax
    syscall
    testq %rax, %rax
    jle   3f
    addq  %rax, %r8
    jmp   1b
3:  movl  %ebx, %edi
    movl  $3, %eax
    syscall

    movq  32(%rsp), %rdi
    call  atoi
    movl  %eax, %r14d
    movq  40(%rsp), %rdi
    call  atoi
    movl  %eax, %r15d
    movq  48(%rsp), %rdi
    call  atoi
    movl  %eax, %ebp

    movl  %r14d, %ecx
    imull %r15d, %ecx
    imull %ebp, %ecx
    testl %ecx, %ecx
    jle   bad
    movl  %ecx, %r11d
    movl  %r11d, %eax
    addq  $14, %rax
    movq  %rax, %r13
    movq  %r13, %rdi
    call  map_anon
    testq %rax, %rax
    js    bad
    movq  %rax, %rdi
    movq  %rax, %r9

    movl  $0x50444142, (%rdi)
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

bad:
    movl  $1, %edi
    movl  $60, %eax
    syscall

atoi:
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
    movl  $5, %eax
    syscall
    testl %eax, %eax
    js    os_fstat_fail
    movq  48(%rsp), %rdx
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

map_anon:
    movq  %rdi, %rsi
    xorl  %edi, %edi
    movl  $3, %edx
    movl  $0x22, %r10d
    movq  $-1, %r8
    xorl  %r9d, %r9d
    movl  $9, %eax
    syscall
    ret
