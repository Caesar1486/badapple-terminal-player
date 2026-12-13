# frames_check — 播放器 plain 文本与 BADP 帧逐字符对照，行尾空格忽略（Windows x64）
# 用法: frames_check.exe <输出.txt> <帧文件> <起始帧> <帧数>
    .text
    .globl tool_main
tool_main:
    push %rbp
    mov  %rsp, %rbp
    sub  $0xa0, %rsp
    cld
    mov  argc(%rip), %eax
    cmp  $5, %eax
    jl   fail

    mov  argvtab+8(%rip), %rcx
    mov  %rcx, -48(%rbp)
    lea  txtbuf(%rip), %rcx
    call set_buf
    mov  -48(%rbp), %rcx
    call read_all
    test %rax, %rax
    jz   fail
    mov  %rdx, -16(%rbp)          # 文本缓冲

    mov  argvtab+16(%rip), %rcx
    mov  %rcx, -48(%rbp)
    lea  frbuf(%rip), %rcx
    call set_buf
    mov  -48(%rbp), %rcx
    call read_all
    test %rax, %rax
    jz   fail
    mov  %rdx, -24(%rbp)          # 帧文件

    mov  (%rdx), %eax
    cmp  $0x50444142, %eax
    jne  fail
    movzwl 6(%rdx), %eax
    mov  %eax, -28(%rbp)          # 宽
    movzwl 8(%rdx), %eax
    mov  %eax, -32(%rbp)          # 高
    mov  -28(%rbp), %eax
    imul -32(%rbp), %eax
    mov  %eax, -36(%rbp)          # 每帧字节

    mov  argvtab+24(%rip), %rcx
    call atoi
    mov  %eax, -40(%rbp)          # 起始帧
    mov  argvtab+32(%rip), %rcx
    call atoi
    mov  %eax, -44(%rbp)          # 帧数
    test %eax, %eax
    jz   fail

    # 当前帧指针 = 帧文件 + 14 + 起始帧 * 每帧字节
    mov  -24(%rbp), %r8
    add  $14, %r8
    mov  -40(%rbp), %eax
    mov  -36(%rbp), %ecx
    imul %ecx, %eax
    movslq %eax, %rax
    add  %rax, %r8
    mov  %r8, -56(%rbp)
    mov  -16(%rbp), %rax
    mov  %rax, -64(%rbp)          # 文本游标

frame_loop:
    cmpl $0, -44(%rbp)
    je   done
    movl $0, -72(%rbp)            # y
row_loop:
    mov  -72(%rbp), %eax
    cmp  -32(%rbp), %eax
    jge  frame_end

    # 行首指针 = 当前帧 + y * 宽
    mov  -56(%rbp), %r8
    mov  -72(%rbp), %eax
    mov  -28(%rbp), %ecx
    imul %ecx, %eax
    movslq %eax, %rax
    add  %r8, %rax
    mov  %rax, -88(%rbp)

    mov  -88(%rbp), %rsi
    lea  ebuf(%rip), %rdi
    lea  chars(%rip), %r10
    xor  %ecx, %ecx
gen:
    mov  -28(%rbp), %eax
    cmp  %eax, %ecx
    jge  gen_done
    movzbl (%rsi,%rcx), %eax
    shr  $6, %eax
    movzbl (%r10,%rax), %eax
    mov  %al, (%rdi,%rcx)
    inc  %ecx
    jmp  gen
gen_done:
    mov  -28(%rbp), %eax
etrim:
    test %eax, %eax
    jz   eready
    cmpb $' ', -1(%rdi,%rax)
    jne  eready
    dec  %eax
    jmp  etrim
eready:
    mov  %eax, -76(%rbp)          # 期望宽

    mov  -64(%rbp), %rsi
    xor  %edx, %edx
as_scan:
    movzbl (%rsi,%rdx), %eax
    test %al, %al
    jz   as_end
    cmp  $10, %al
    je   as_end
    cmp  $13, %al
    je   as_end
    inc  %rdx
    jmp  as_scan
as_end:
    mov  %edx, %eax
atrim:
    test %eax, %eax
    jz   aready
    cmpb $' ', -1(%rsi,%rax)
    jne  aready
    dec  %eax
    jmp  atrim
aready:
    mov  %eax, -80(%rbp)          # 实际宽
    mov  -76(%rbp), %r10d
    cmp  %eax, %r10d
    jne  fail

    mov  -76(%rbp), %r11d
    xor  %r8d, %r8d
cmp_loop:
    cmp  %r11d, %r8d
    jge  cmp_ok
    movzbl (%rdi,%r8), %eax
    mov  -64(%rbp), %rsi
    movzbl (%rsi,%r8), %r9d
    cmp  %r9d, %eax
    jne  fail
    inc  %r8
    jmp  cmp_loop
cmp_ok:
    mov  -64(%rbp), %rax
    mov  -80(%rbp), %ecx
    add  %rcx, %rax
    movzbl (%rax), %edx
    test %dl, %dl
    jz   no_adv
    inc  %rax
no_adv:
    mov  %rax, -64(%rbp)
    incl -72(%rbp)
    jmp  row_loop
frame_end:
    mov  -36(%rbp), %ecx
    add  %rcx, -56(%rbp)
    decl -44(%rbp)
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

    .include "entry.inc"

    .section .rodata
chars:  .ascii " .*#"
msg_ok: .asciz "OK\n"
msg_bad:.asciz "FAIL\n"
    .bss
    .balign 4096
txtbuf: .skip 41943040
frbuf:  .skip 41943040
ebuf:   .skip 4096
