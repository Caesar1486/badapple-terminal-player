# Windows x64 入口与公共 IO（不经 CRT，_start 直连 kernel32）
# 提供: g_argc(%rip)、argvtab(%rip)；子工具只需实现 tool_main
    .text
    .globl _start
_start:
    sub  $0x28, %rsp
    call *__imp_GetCommandLineA(%rip)
    lea  argvtab(%rip), %r11
    mov  %rax, (%r11)          # argv[0] = 命令行起点（程序路径）
    add  $8, %r11
    movq $1, argc(%rip)        # argc 含程序名，与常规 argv 一致
    mov  %rax, %rdx
    cmpb $'"', (%rdx)
    jne  skip_prog
    inc  %rdx
skip_qprog:
    movzbl (%rdx), %eax
    test %al, %al
    jz   parse_done
    cmp  $'"', %al
    je   skip_sp
    inc  %rdx
    jmp  skip_qprog
skip_prog:
    movzbl (%rdx), %eax
    test %al, %al
    jz   parse_done
    cmp  $' ', %al
    je   after_prog
    inc  %rdx
    jmp  skip_prog
after_prog:
loop_arg:
    movzbl (%rdx), %eax
    test %al, %al
    jz   parse_done
    cmp  $' ', %al
    je   skip_sp
    cmpb $'"', %al
    jne  plain_arg
    inc  %rdx
    mov  %rdx, %rcx            # 引号内起点
quot_scan:
    movzbl (%rdx), %eax
    test %al, %al
    jz   quot_end
    cmp  $'"', %al
    je   quot_close
    inc  %rdx
    jmp  quot_scan
quot_close:
    movb $0, (%rdx)
    inc  %rdx
    jmp  store_arg
quot_end:
    movb $0, (%rdx)
store_arg:
    mov  %rcx, (%r11)
    add  $8, %r11
    incq argc(%rip)
    jmp  loop_arg
plain_arg:
    mov  %rdx, %rcx
plain_scan:
    movzbl (%rdx), %eax
    test %al, %al
    jz   plain_end
    cmp  $' ', %al
    je   plain_end
    inc  %rdx
    jmp  plain_scan
plain_end:
    cmpb $0, (%rdx)
    je   plain_close
    movb $0, (%rdx)
    inc  %rdx
plain_close:
    mov  %rcx, (%r11)
    add  $8, %r11
    incq argc(%rip)
    jmp  loop_arg
skip_sp:
    inc  %rdx
    jmp  loop_arg
parse_done:
    call tool_main
    mov  %eax, %ecx
    call *__imp_ExitProcess(%rip)
    hlt

set_buf:                        # rcx=缓冲
    mov  %rcx, curaddr(%rip)
    ret

read_all:                       # rcx=路径 -> rax=长度 rdx=缓冲
    push %rbp
    mov  %rsp, %rbp
    sub  $0x80, %rsp
    mov  %rcx, -8(%rbp)
    mov  $0x80000000, %edx
    mov  $1, %r8d
    xor  %r9d, %r9d
    movq $3, 0x20(%rsp)
    movq $0x80, 0x28(%rsp)
    movq $0, 0x30(%rsp)
    lea  m_r1(%rip), %rcx
    call err_out
    mov  -8(%rbp), %rcx
    call err_out
    mov  -8(%rbp), %rcx
    call *__imp_CreateFileA(%rip)
    mov  %rax, -48(%rbp)
    lea  m_r2(%rip), %rcx
    call err_out
    mov  -48(%rbp), %rax
    cmp  $-1, %rax
    je   ra_fail_create
    mov  %rax, -16(%rbp)
    mov  curaddr(%rip), %rax
    mov  %rax, -24(%rbp)
    movq $0, -32(%rbp)
ra_loop:
    mov  -16(%rbp), %rcx
    mov  -24(%rbp), %rdx
    add  -32(%rbp), %rdx
    mov  $0x40000000, %r8d
    lea  -40(%rbp), %r9
    movq $0, 0x20(%rsp)
    lea  m_r3(%rip), %rcx
    call err_out
    call *__imp_ReadFile(%rip)
    mov  %eax, -52(%rbp)
    lea  m_r4(%rip), %rcx
    call err_out
    mov  -52(%rbp), %eax
    test %eax, %eax
    jz   ra_fail_read
    mov  -40(%rbp), %rax
    add  %rax, -32(%rbp)
    test %rax, %rax
    jnz  ra_loop
    mov  -16(%rbp), %rcx
    call *__imp_CloseHandle(%rip)
    mov  -32(%rbp), %rax
    mov  -24(%rbp), %rdx
    leave
    ret
ra_fail_create:
    call *__imp_GetLastError(%rip)
    mov  %eax, last_err(%rip)
    xor  %eax, %eax
    leave
    ret
ra_fail_read:
    call *__imp_GetLastError(%rip)
    add  $900000, %eax
    mov  %eax, last_err(%rip)
    xor  %eax, %eax
    leave
    ret

write_all:                      # rcx=路径 rdx=数据 r8=长度 -> eax=1 成功
    push %rbp
    mov  %rsp, %rbp
    sub  $0x80, %rsp
    mov  %rdx, -8(%rbp)
    mov  %r8, -16(%rbp)
    mov  $0x40000000, %edx
    xor  %r8d, %r8d
    xor  %r9d, %r9d
    movq $2, 0x20(%rsp)
    movq $0x80, 0x28(%rsp)
    movq $0, 0x30(%rsp)
    call *__imp_CreateFileA(%rip)
    cmp  $-1, %rax
    je   wa_fail
    mov  %rax, -24(%rbp)
    mov  %rax, %rcx
    mov  -8(%rbp), %rdx
    mov  -16(%rbp), %r8
    lea  -32(%rbp), %r9
    movq $0, 0x20(%rsp)
    call *__imp_WriteFile(%rip)
    mov  %eax, -36(%rbp)
    mov  -24(%rbp), %rcx
    call *__imp_CloseHandle(%rip)
    mov  -36(%rbp), %eax
    leave
    ret
wa_fail:
    xor  %eax, %eax
    leave
    ret

atoi:                           # rcx=串 -> eax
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

err_out:                        # rcx=ANSI 串 -> 写 stderr
    push %rbp
    mov  %rsp, %rbp
    sub  $0x60, %rsp
    mov  %rcx, -8(%rbp)
    mov  $-12, %ecx
    call *__imp_GetStdHandle(%rip)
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
    call *__imp_WriteFile(%rip)
    leave
    ret

    .section .rodata
m_r1: .asciz "R1\n"
m_r2: .asciz "R2\n"
m_r3: .asciz "R3\n"
m_r4: .asciz "R4\n"
    .bss
    .balign 8
argc:    .skip 8
argvtab: .skip 128
curaddr: .skip 8
last_err: .skip 8
