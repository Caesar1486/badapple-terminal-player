# frames60 — 把 BADP v2 帧文件每帧复制一份，生成 60fps 副本（Windows x64）
# 用法: frames60.exe [输入] [输出]，默认 data/frames.bin -> data/frames60.bin
# 退出码: 0 成功；非 0 为参数、IO 或格式错误
    .text
    .globl tool_main
tool_main:
    push %rbp
    mov  %rsp, %rbp
    sub  $0x80, %rsp
    mov  argc(%rip), %eax
    cmp  $2, %eax
    jl   use_in_default
    mov  argvtab+8(%rip), %rcx
    jmp  have_in
use_in_default:
    lea  d_in(%rip), %rcx
have_in:
    mov  %rcx, -40(%rbp)
    mov  -40(%rbp), %rcx
    call read_all
    test %rax, %rax
    jz   bad_read
    mov  %rax, -24(%rbp)

    mov  %rdx, %rsi
    mov  (%rsi), %eax
    cmp  $0x50444142, %eax
    jne  bad_head
    movzwl 6(%rsi), %r8d
    movzwl 8(%rsi), %r9d
    imul %r9d, %r8d
    mov  %r8d, -28(%rbp)       # 每帧字节
    mov  10(%rsi), %r10d       # 帧数
    test %r10d, %r10d
    jz   bad_head
    mov  %r10d, -72(%rbp)      # 帧数另存
    mov  %rsi, -80(%rbp)       # 帧数据起点

    mov  %r10d, %eax
    imul %r8d, %eax
    add  %eax, %eax
    add  $14, %eax
    movslq %eax, %rcx
    call alloc
    test %rax, %rax
    jz   bad_alloc
    mov  %rax, %rdi
    mov  %rax, -56(%rbp)
    mov  -80(%rbp), %rsi
    mov  -72(%rbp), %r10d
    mov  (%rsi), %rax
    mov  %rax, (%rdi)
    mov  8(%rsi), %eax
    mov  %eax, 8(%rdi)
    lea  (%r10,%r10), %eax
    mov  %eax, 10(%rdi)
    add  $14, %rdi
    add  $14, %rsi
    mov  %r10d, -32(%rbp)
    # 校验：读到的字节数应等于 14 + 帧数 * 每帧字节
    mov  -28(%rbp), %ecx
    mov  -72(%rbp), %eax
    imul %ecx, %eax
    add  $14, %eax
    cmp  -24(%rbp), %rax
    jne  bad_size
    mov  -72(%rbp), %r11d
    cld
copy_frame:
    mov  -28(%rbp), %ecx
    mov  %rsi, -48(%rbp)
    rep movsb
    mov  -48(%rbp), %rsi
    mov  -28(%rbp), %ecx
    rep movsb
    dec  %r11d
    jnz  copy_frame

    mov  argc(%rip), %eax
    cmp  $3, %eax
    jl   use_out_default
    mov  argvtab+16(%rip), %rcx
    jmp  have_out
use_out_default:
    lea  d_out(%rip), %rcx
have_out:
    mov  -56(%rbp), %rdx
    mov  -28(%rbp), %r8d
    imul -32(%rbp), %r8d
    add  %r8d, %r8d
    add  $14, %r8
    call write_all
    test %eax, %eax
    jz   bad_write
    xor  %eax, %eax
    leave
    ret
bad_read:
    lea  msg_read(%rip), %rcx
    call err_out
    mov  last_err(%rip), %eax
    leave
    ret
bad_head:
    lea  msg_head(%rip), %rcx
    call err_out
    mov  $4, %eax
    leave
    ret
bad_size:
    lea  msg_size(%rip), %rcx
    call err_out
    mov  -24(%rbp), %rcx
    call err_num
    mov  -28(%rbp), %eax
    mov  -72(%rbp), %ecx
    imul %ecx, %eax
    add  $14, %eax
    mov  %eax, %ecx
    call err_num
    mov  $6, %eax
    leave
    ret
bad_alloc:
    lea  msg_alloc(%rip), %rcx
    call err_out
    mov  $7, %eax
    leave
    ret
bad_write:
    lea  msg_write(%rip), %rcx
    call err_out
    mov  $5, %eax
    leave
    ret

    .include "entry.inc"

    .section .rodata
d_in:      .asciz "data\\frames.bin"
d_out:     .asciz "data\\frames60.bin"
msg_read:  .asciz "frames60: 打不开输入\n"
msg_head:  .asciz "frames60: 头不对或帧数为 0\n"
msg_write: .asciz "frames60: 写不出去\n"
msg_size:  .asciz "frames60: 读到的字节与头不一致\n"
msg_alloc: .asciz "frames60: 分配输出缓冲失败\n"
    .bss
    .balign 8
