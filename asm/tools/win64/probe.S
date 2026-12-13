# probe — 探针：直接调用、经标准 helper 调用、经错位 helper 调用各一次
    .text
    .globl tool_main
tool_main:
    push %rbp
    mov  %rsp, %rbp
    sub  $0x80, %rsp
    mov  argc(%rip), %eax
    cmp  $2, %eax
    jl   no_arg
    mov  argvtab+8(%rip), %rcx
    mov  %rcx, -8(%rbp)

    lea  p_direct(%rip), %rcx
    call err_out
    mov  -8(%rbp), %rcx
    call mk_open
    mov  %eax, -12(%rbp)
    call say_res

    lea  p_std(%rip), %rcx
    call err_out
    mov  -8(%rbp), %rcx
    call h_std
    mov  %eax, -12(%rbp)
    call say_res

    lea  p_mis(%rip), %rcx
    call err_out
    mov  -8(%rbp), %rcx
    call h_mis
    mov  %eax, -12(%rbp)
    call say_res

    xor  %eax, %eax
    leave
    ret

# 直接在调用者内建文件再关掉；入参 rcx=路径，返回 eax=1 成功
mk_open:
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
    mov  -8(%rbp), %rcx
    call *__imp_CreateFileA(%rip)
    cmp  $-1, %rax
    je   mk_bad
    mov  %rax, %rcx
    call *__imp_CloseHandle(%rip)
    mov  $1, %eax
    leave
    ret
mk_bad:
    mov  $0, %eax
    leave
    ret

h_std:
    jmp  mk_open

h_mis:
    push %rbp
    mov  %rsp, %rbp
    sub  $0x88, %rsp
    mov  %rcx, -8(%rbp)
    mov  $0x80000000, %edx
    mov  $1, %r8d
    xor  %r9d, %r9d
    movq $3, 0x20(%rsp)
    movq $0x80, 0x28(%rsp)
    movq $0, 0x30(%rsp)
    mov  -8(%rbp), %rcx
    call *__imp_CreateFileA(%rip)
    cmp  $-1, %rax
    je   hm_bad
    mov  %rax, %rcx
    call *__imp_CloseHandle(%rip)
    mov  $1, %eax
    leave
    ret
hm_bad:
    mov  $0, %eax
    leave
    ret

say_res:
    cmp  $1, %eax
    jne  say_no
    lea  p_ok(%rip), %rcx
    call err_out
    ret
say_no:
    lea  p_no(%rip), %rcx
    call err_out
    ret

no_arg:
    lea  p_noarg(%rip), %rcx
    call err_out
    mov  $9, %eax
    leave
    ret

    .include "entry.inc"
    .section .rodata
p_noarg:  .asciz "probe: 缺参数\n"
p_direct: .asciz "probe: 直接调用 "
p_std:    .asciz "probe: 标准 helper "
p_mis:    .asciz "probe: 错位 helper "
p_ok:     .asciz "OK\n"
p_no:     .asciz "失败\n"
