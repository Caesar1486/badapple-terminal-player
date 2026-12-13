# probe — 探针：属性查询与建文件各走一次，按结果分档返回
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
    lea  p_attr(%rip), %rcx
    call err_out
    mov  -8(%rbp), %rcx
    call *__imp_GetFileAttributesA(%rip)
    cmp  $-1, %eax
    je   attr_bad
    lea  p_attr_ok(%rip), %rcx
    call err_out
    jmp  try_open
attr_bad:
    lea  p_attr_no(%rip), %rcx
    call err_out
try_open:
    lea  p_open(%rip), %rcx
    call err_out
    mov  -8(%rbp), %rcx
    mov  $0x80000000, %edx
    mov  $1, %r8d
    xor  %r9d, %r9d
    movq $3, 0x20(%rsp)
    movq $0x80, 0x28(%rsp)
    movq $0, 0x30(%rsp)
    call *__imp_CreateFileA(%rip)
    cmp  $-1, %rax
    je   open_bad
    lea  p_open_ok(%rip), %rcx
    call err_out
    mov  %rax, %rcx
    call *__imp_CloseHandle(%rip)
    xor  %eax, %eax
    leave
    ret
open_bad:
    lea  p_open_no(%rip), %rcx
    call err_out
    mov  $7, %eax
    leave
    ret
no_arg:
    lea  p_noarg(%rip), %rcx
    call err_out
    mov  $9, %eax
    leave
    ret

    .include "entry.inc"
    .section .rodata
p_noarg:   .asciz "probe: 缺参数\n"
p_attr:    .asciz "probe: 查属性\n"
p_attr_ok: .asciz "probe: 属性 OK\n"
p_attr_no: .asciz "probe: 属性失败\n"
p_open:    .asciz "probe: 建文件\n"
p_open_ok: .asciz "probe: 建文件 OK\n"
p_open_no: .asciz "probe: 建文件失败\n"
