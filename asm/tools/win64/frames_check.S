# frames_check — 播放器 --plain 文本 与 BADP 帧逐字符对照（Windows x64）
# 用法: frames_check.exe <输出.txt> <帧文件> <起始帧> <帧数>
    .text
    .globl main
main:
    push %rbp
    mov  %rsp, %rbp
    sub  $0xb0, %rsp
    mov  %rcx, -8(%rbp)
    mov  %rdx, -16(%rbp)
    cmpq $5, -8(%rbp)
    jl   fail

    lea  txtbuf(%rip), %rcx
    call set_buf
    mov  -16(%rbp), %rax
    mov  8(%rax), %rcx
    call read_all
    test %rax, %rax
    jz   fail
    mov  %rdx, -24(%rbp)

    lea  frbuf(%rip), %rcx
    call set_buf
    mov  -16(%rbp), %rax
    mov  16(%rax), %rcx
    call read_all
    test %rax, %rax
    jz   fail
    mov  %rdx, -32(%rbp)

    mov  (%rdx), %eax
    cmp  $0x50444142, %eax
    jne  fail
    movzwl 6(%rdx), %eax
    mov  %eax, -40(%rbp)          # 宽
    movzwl 8(%rdx), %eax
    mov  %eax, -44(%rbp)          # 高
    imul -44(%rbp), %eax
    mov  %eax, -48(%rbp)          # 每帧字节

    mov  -16(%rbp), %rax
    mov  24(%rax), %rcx
    call atoi
    mov  %eax, -52(%rbp)          # 起始帧
    mov  -16(%rbp), %rax
    mov  32(%rax), %rcx
    call atoi
    mov  %eax, -56(%rbp)          # 帧数
    test %eax, %eax
    jz   fail

    mov  -32(%rbp), %rax
    add  $14, %rax
    mov  -52(%rbp), %ecx
    imul -48(%rbp), %ecx
    add  %rcx, %rax
    mov  %rax, -64(%rbp)          # 当前帧指针
    mov  -24(%rbp), %rax
    mov  %rax, -72(%rbp)          # 文本游标

frame_loop:
    cmpl $0, -56(%rbp)
    je   done
    movl $0, -80(%rbp)            # y
row_loop:
    mov  -80(%rbp), %eax
    cmp  -44(%rbp), %eax
    jge  frame_end

    mov  -64(%rbp), %rsi
    mov  -80(%rbp), %eax
    imul -40(%rbp), %eax
    add  %rax, %rsi               # 该行灰度
    lea  ebuf(%rip), %rdi
    xor  %ecx, %ecx
gen:
    cmp  -40(%rbp), %ecx
    jge  gen_done
    movzbl (%rsi,%rcx), %eax
    shr  $6, %eax
    lea  chars(%rip), %r8
    movzbl (%r8,%rax), %eax
    mov  %al, (%rdi,%rcx)
    inc  %rcx
    jmp  gen
gen_done:
    mov  -72(%rbp), %rsi          # 文本行首
    xor  %ecx, %ecx
as_scan:
    movzbl (%rsi,%rcx), %eax
    test %al, %al
    jz   as_end
    cmp  $10, %al
    je   as_end
    cmp  $13, %al
    je   as_end
    inc  %rcx
    jmp  as_scan
as_end:
    mov  %rcx, -88(%rbp)          # 行宽
    mov  -40(%rbp), %eax
    cmp  %eax, %ecx
    jle  1f
    mov  %rax, %rcx               # 比较长度取较宽
1:  mov  %rcx, -96(%rbp)
    xor  %ecx, %ecx
    lea  ebuf(%rip), %rdi
cmp_loop:
    cmp  -96(%rbp), %ecx
    jge  cmp_ok
    mov  $' ', %eax
    cmp  -40(%rbp), %ecx
    jge  2f
    movzbl (%rdi,%rcx), %eax
2:  mov  $' ', %edx
    cmp  -88(%rbp), %ecx
    jge  3f
    movzbl (%rsi,%rcx), %edx
3:  cmp  %edx, %eax
    jne  fail
    inc  %rcx
    jmp  cmp_loop
cmp_ok:
    mov  -88(%rbp), %rax
    add  %rsi, %rax
    inc  %rax
    mov  %rax, -72(%rbp)
    incl -80(%rbp)
    jmp  row_loop
frame_end:
    mov  -48(%rbp), %eax
    add  %rax, -64(%rbp)
    decl -56(%rbp)
    jmp  frame_loop

done:
    lea  msg_ok(%rip), %rcx
    call err_out
    xor  %eax, %eax
    leave
    ret
fail:
    lea  msg_bad(%rip), %rcx
    call err_out
    mov  $1, %eax
    leave
    ret

    .include "common.inc"

    .section .rodata
chars:  .ascii " .*#"
msg_ok: .asciz "OK\n"
msg_bad:.asciz "FAIL\n"
    .bss
    .balign 4096
txtbuf:  .skip 41943040
frbuf:   .skip 41943040
ebuf:    .skip 4096
curaddr: .skip 8
