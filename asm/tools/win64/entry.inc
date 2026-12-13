# Windows x64 入口与公共 IO：_start 解析命令行后调用 tool_main
# 提供 argc、argvtab、read_all / read_exact / write_all / write_exact / atoi / err_out / set_buf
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

read_all:                       # rcx=路径 -> rax=长度 rdx=缓冲；失败 rax=0
    push %rbp
    mov  %rsp, %rbp
    sub  $0x80, %rsp
    mov  %rcx, -8(%rbp)
    mov  -8(%rbp), %rcx
    mov  $0x80000000, %edx       # GENERIC_READ
    mov  $1, %r8d                # FILE_SHARE_READ
    xor  %r9d, %r9d
    movq $3, 0x20(%rsp)          # OPEN_EXISTING
    movq $0x80, 0x28(%rsp)       # FILE_ATTRIBUTE_NORMAL
    movq $0, 0x30(%rsp)
    call *__imp_CreateFileA(%rip)
    cmp  $-1, %rax
    je   ra_fail_create
    mov  %rax, -16(%rbp)         # 句柄
    mov  %rax, %rcx
    lea  -48(%rbp), %rdx
    call *__imp_GetFileSizeEx(%rip)
    test %eax, %eax
    jz   ra_fail_size
    mov  -48(%rbp), %r8
    test %r8, %r8
    jz   ra_fail_size
    xor  %ecx, %ecx
    mov  %r8, %rdx
    mov  $0x3000, %r8d           # MEM_COMMIT|MEM_RESERVE
    mov  $4, %r9d                # PAGE_READWRITE
    call *__imp_VirtualAlloc(%rip)
    test %rax, %rax
    jz   ra_fail_alloc
    mov  %rax, -24(%rbp)         # 缓冲
    movq $0, -32(%rbp)           # 已读
ra_loop:
    mov  -32(%rbp), %rax
    cmp  -48(%rbp), %rax
    jae  ra_done
    mov  -16(%rbp), %rcx
    mov  -24(%rbp), %rdx
    add  %rax, %rdx
    mov  -48(%rbp), %r8
    sub  %rax, %r8
    lea  -40(%rbp), %r9
    movq $0, 0x20(%rsp)
    call *__imp_ReadFile(%rip)
    test %eax, %eax
    jz   ra_fail_read
    mov  -40(%rbp), %eax
    test %eax, %eax
    jz   ra_fail_read
    add  %rax, -32(%rbp)
    jmp  ra_loop
ra_done:
    mov  -16(%rbp), %rcx
    call *__imp_CloseHandle(%rip)
    mov  -48(%rbp), %rax
    mov  -24(%rbp), %rdx
    leave
    ret
ra_fail_size:
    mov  -16(%rbp), %rcx
    call *__imp_CloseHandle(%rip)
    movl $65533, last_err(%rip)
    xor  %eax, %eax
    leave
    ret
ra_fail_alloc:
    mov  -16(%rbp), %rcx
    call *__imp_CloseHandle(%rip)
    movl $65532, last_err(%rip)
    xor  %eax, %eax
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
    mov  %eax, last_err(%rip)
    mov  -16(%rbp), %rcx
    call *__imp_CloseHandle(%rip)
    xor  %eax, %eax
    leave
    ret

alloc:                          # rcx=字节数 -> rax=缓冲（失败 0）
    sub  $0x28, %rsp
    mov  %rcx, %rdx
    xor  %ecx, %ecx
    mov  $0x3000, %r8d
    mov  $4, %r9d
    call *__imp_VirtualAlloc(%rip)
    add  $0x28, %rsp
    test %rax, %rax
    jnz  al_ok
    movl $65531, last_err(%rip)
al_ok:
    ret

read_exact:                     # rcx=句柄 rdx=缓冲 r8=长度 -> eax=1 全部读到
    push %rbp
    mov  %rsp, %rbp
    sub  $0x80, %rsp
    mov  %rcx, -8(%rbp)
    mov  %rdx, -16(%rbp)
    mov  %r8, -24(%rbp)
    movq $0, -32(%rbp)
re_loop:
    mov  -32(%rbp), %rax
    cmp  -24(%rbp), %rax
    jae  re_ok
    mov  -8(%rbp), %rcx
    mov  -16(%rbp), %rdx
    add  %rax, %rdx
    mov  -24(%rbp), %r8
    sub  %rax, %r8
    lea  -40(%rbp), %r9
    movq $0, 0x20(%rsp)
    call *__imp_ReadFile(%rip)
    test %eax, %eax
    jz   re_fail
    mov  -40(%rbp), %eax
    test %eax, %eax
    jz   re_fail
    add  %rax, -32(%rbp)
    jmp  re_loop
re_ok:
    mov  $1, %eax
    leave
    ret
re_fail:
    call *__imp_GetLastError(%rip)
    test %eax, %eax
    jnz  re_keep
    movl $65534, last_err(%rip)
    jmp  re_out
re_keep:
    mov  %eax, last_err(%rip)
re_out:
    xor  %eax, %eax
    leave
    ret

write_exact:                    # rcx=句柄 rdx=缓冲 r8=长度 -> eax=1 全部写出
    push %rbp
    mov  %rsp, %rbp
    sub  $0x80, %rsp
    mov  %rcx, -8(%rbp)
    mov  %rdx, -16(%rbp)
    mov  %r8, -24(%rbp)
    movq $0, -32(%rbp)
we_loop:
    mov  -32(%rbp), %rax
    cmp  -24(%rbp), %rax
    jae  we_ok
    mov  -8(%rbp), %rcx
    mov  -16(%rbp), %rdx
    add  %rax, %rdx
    mov  -24(%rbp), %r8
    sub  %rax, %r8
    lea  -40(%rbp), %r9
    movq $0, 0x20(%rsp)
    call *__imp_WriteFile(%rip)
    test %eax, %eax
    jz   we_fail
    mov  -40(%rbp), %eax
    test %eax, %eax
    jz   we_fail
    add  %rax, -32(%rbp)
    jmp  we_loop
we_ok:
    mov  $1, %eax
    leave
    ret
we_fail:
    call *__imp_GetLastError(%rip)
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

err_num:                        # rcx=无符号数 -> 写 stderr 十进制
    push %rbp
    mov  %rsp, %rbp
    sub  $0x60, %rsp
    mov  %rcx, %rax
    lea  -16(%rbp), %r8
    movb $0, (%r8)
    mov  $10, %r9d
en_loop:
    xor  %edx, %edx
    div  %r9
    add  $'0', %dl
    dec  %r8
    mov  %dl, (%r8)
    test %rax, %rax
    jnz  en_loop
    mov  %r8, %rcx
    call err_out
    leave
    ret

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

    .bss
    .balign 8
argc:    .skip 8
argvtab: .skip 128
curaddr: .skip 8
last_err: .skip 8
