# frames60 — 帧文件每帧复制（Windows x64，kernel32，main 由 mingw CRT 调用）
# 用法: frames60.exe [输入] [输出]
    .text
    .globl main
main:
    push %rbp
    mov  %rsp, %rbp
    sub  $0x80, %rsp
    mov  %rcx, -8(%rbp)         # argc
    mov  %rdx, -16(%rbp)        # argv

    mov  -16(%rbp), %rax
    cmpq $2, -8(%rbp)
    jl   1f
    mov  8(%rax), %rcx
    jmp  2f
1:  lea  d_in(%rip), %rcx
2:  xor  %edx, %edx
    call read_all               # rax=长度, rdx=缓冲
    test %rax, %rax
    jz   bad
    mov  %rax, -24(%rbp)

    mov  %rdx, %rsi
    mov  (%rsi), %eax
    cmp  $0x50444142, %eax
    jne  bad
    movzwl 6(%rsi), %r8d        # 宽
    movzwl 8(%rsi), %r9d        # 高
    imul %r9d, %r8d
    mov  %r8d, -28(%rbp)        # 帧字节
    mov  10(%rsi), %r10d        # 帧数
    test %r10d, %r10d
    jz   bad

    lea  outbuf(%rip), %rdi
    mov  (%rsi), %rax
    mov  %rax, (%rdi)
    mov  8(%rsi), %eax
    mov  %eax, 8(%rdi)
    lea  (%r10,%r10), %eax
    mov  %eax, 10(%rdi)
    add  $14, %rdi
    add  $14, %rsi

    mov  %r10d, -32(%rbp)
    mov  %r10d, %r11d
3:  mov  -28(%rbp), %ecx
    mov  %rdi, %rax
4:  test %ecx, %ecx
    jz   5f
    mov  (%rsi), %dl
    mov  %dl, (%rax)
    inc  %rsi
    inc  %rax
    dec  %ecx
    jmp  4b
5:  mov  -28(%rbp), %ecx
    mov  %rax, %rdi
6:  test %ecx, %ecx
    jz   7f
    mov  (%rsi), %dl
    mov  %dl, (%rax)
    inc  %rsi
    inc  %rax
    dec  %ecx
    jmp  6b
7:  mov  %rax, %rdi
    dec  %r11d
    jnz  3b

    mov  -16(%rbp), %rax
    cmpq $3, -8(%rbp)
    jl   8f
    mov  16(%rax), %rcx
    jmp  9f
8:  lea  d_out(%rip), %rcx
9:  lea  outbuf(%rip), %rdx
    mov  -28(%rbp), %r8d
    mov  10-14+14(%rdx), %r9d   # n
    imul %r8d, %r9d
    add  $14, %r9
    call write_all
    test %eax, %eax
    jz   bad
    xor  %eax, %eax
    leave
    ret
bad:
    lea  msg(%rip), %rcx
    call err_out
    mov  $1, %eax
    leave
    ret

# rcx=路径 -> rax=长度 rdx=缓冲（.bss 中的 inbuf）
read_all:
    push %rbp
    mov  %rsp, %rbp
    sub  $0x80, %rsp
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
    lea  inbuf(%rip), %rdx
    mov  %rdx, -24(%rbp)
    xor  %r8d, %r8d
ra_loop:
    mov  %r8, -32(%rbp)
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

# rcx=路径 rdx=数据 r8=长度 -> eax=1 成功
write_all:
    push %rbp
    mov  %rsp, %rbp
    sub  $0x80, %rsp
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

# rcx=ANSI 字符串
err_out:
    push %rbp
    mov  %rsp, %rbp
    sub  $0x60, %rsp
    mov  %rcx, -8(%rbp)
    mov  $-12, %ecx
    call GetStdHandle
    mov  %rax, -16(%rbp)
    mov  -8(%rbp), %rcx
    mov  %rcx, %rdx
    xor  %r8d, %r8d
eo_len:
    cmpb $0, (%rdx,%r8)
    jz   eo_go
    inc  %r8
    jmp  eo_len
eo_go:
    lea  -24(%rbp), %r9
    movq $0, 0x20(%rsp)
    call WriteFile
    leave
    ret

    .section .rodata
d_in:  .asciz "data\\frames.bin"
d_out: .asciz "data\\frames60.bin"
msg:   .asciz "frames60: 读取或写入失败\n"
    .bss
    .balign 4096
inbuf:  .skip 41943040
outbuf: .skip 83886080
