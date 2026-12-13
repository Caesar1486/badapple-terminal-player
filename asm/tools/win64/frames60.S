# frames60 — 帧文件每帧复制（Windows x64，_start + kernel32）
# 用法: frames60.exe [输入] [输出]
    .text
    .globl tool_main
tool_main:
    lea  m_a1(%rip), %rcx
    call err_out
    mov  argc(%rip), %eax
    cmp  $2, %eax
    jl   dbg_low
    mov  argvtab+8(%rip), %rcx
    call err_out
    lea  m_nl(%rip), %rcx
    call err_out
    cmp  $3, %eax
    jl   dbg_low
    mov  argvtab+16(%rip), %rcx
    call err_out
dbg_low:
    lea  m_nl(%rip), %rcx
    call err_out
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
    lea  inbuf(%rip), %rcx
    call set_buf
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
copy_frame:
    mov  -28(%rbp), %ecx
    rep movsb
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
    lea  outbuf(%rip), %rdx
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
m_a1:      .asciz "DBG argv1=["
m_nl:      .asciz "]\n"
msg_head:  .asciz "frames60: 头不对或帧数为 0\n"
msg_write: .asciz "frames60: 写不出去\n"
    .bss
    .balign 4096
inbuf:  .skip 41943040
outbuf: .skip 83886080
