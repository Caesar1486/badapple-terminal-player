# 公共 IO 与工具函数（Windows x64，kernel32）
set_buf:                        # rcx=目标缓冲
    mov  %rcx, curaddr(%rip)
    ret

read_all:                       # rcx=路径 -> rax=长度 rdx=缓冲
    push %rbp
    mov  %rsp, %rbp
    sub  $0x40, %rsp
    mov  %rcx, -8(%rbp)
    mov  $0x80000000, %edx
    xor  %r8d, %r8d
    xor  %r9d, %r9d
    movq $3, 0x20(%rsp)
    movq $0, 0x28(%rsp)
    movq $0, 0x30(%rsp)
    call CreateFileA
    cmp  $-1, %rax
    je   ra_fail
    mov  %rax, -16(%rbp)
    mov  curaddr(%rip), %rdx
    mov  %rdx, -24(%rbp)
    movq $0, -32(%rbp)
ra_loop:
    mov  -16(%rbp), %rcx
    mov  -24(%rbp), %rdx
    add  -32(%rbp), %rdx
    mov  $0x40000000, %r8d
    lea  -40(%rbp), %r9
    movq $0, 0x20(%rsp)
    call ReadFile
    test %eax, %eax
    jz   ra_fail
    mov  -40(%rbp), %rax
    add  %rax, -32(%rbp)
    test %rax, %rax
    jnz  ra_loop
    mov  -16(%rbp), %rcx
    call CloseHandle
    mov  -32(%rbp), %rax
    mov  -24(%rbp), %rdx
    leave
    ret
ra_fail:
    xor  %eax, %eax
    leave
    ret

write_all:                      # rcx=路径 rdx=数据 r8=长度 -> eax=1 成功
    push %rbp
    mov  %rsp, %rbp
    sub  $0x40, %rsp
    mov  %rdx, -8(%rbp)
    mov  %r8, -16(%rbp)
    mov  $0x40000000, %edx
    xor  %r8d, %r8d
    xor  %r9d, %r9d
    movq $2, 0x20(%rsp)
    movq $0, 0x28(%rsp)
    movq $0, 0x30(%rsp)
    call CreateFileA
    cmp  $-1, %rax
    je   wa_fail
    mov  %rax, -24(%rbp)
    mov  %rax, %rcx
    mov  -8(%rbp), %rdx
    mov  -16(%rbp), %r8
    lea  -32(%rbp), %r9
    movq $0, 0x20(%rsp)
    call WriteFile
    mov  %eax, -36(%rbp)
    mov  -24(%rbp), %rcx
    call CloseHandle
    mov  -36(%rbp), %eax
    leave
    ret
wa_fail:
    xor  %eax, %eax
    leave
    ret

atoi:                           # rcx=字符串 -> eax
    xor  %eax, %eax
    xor  %r8d, %r8d
a1: movzbl (%rcx), %r8d
    cmp  $'0', %r8d
    jl   a2
    cmp  $'9', %r8d
    jg   a2
    imul $10, %eax, %eax
    sub  $'0', %r8d
    add  %r8d, %eax
    inc  %rcx
    jmp  a1
a2: ret

err_out:                        # rcx=ANSI 串
    push %rbp
    mov  %rsp, %rbp
    sub  $0x30, %rsp
    mov  %rcx, -8(%rbp)
    mov  $-12, %ecx
    call GetStdHandle
    mov  %rax, -16(%rbp)
    mov  -8(%rbp), %rdx
    xor  %r8d, %r8d
eo_len:
    cmpb $0, (%rdx,%r8)
    jz   eo_go
    inc  %r8
    jmp  eo_len
eo_go:
    mov  -16(%rbp), %rcx
    lea  -24(%rbp), %r9
    movq $0, 0x20(%rsp)
    call WriteFile
    leave
    ret
