# frames_check — 播放器 plain 文本与 BADP v2 帧数据逐字符对照，行尾空格忽略（Windows x64）
# 用法: frames_check.exe <输出.txt> <帧文件> <起始帧> <帧数>
# 输出: 一致打印 OK 并退出 0；不一致打印帧序号、行号、列号和两个字符，退出 1
    .text
    .globl tool_main
tool_main:
    push %rbp
    mov  %rsp, %rbp
    sub  $0x1e0, %rsp
    cld
    movl $0, -96(%rbp)              # 当前帧偏移
    mov  argc(%rip), %eax
    cmp  $5, %eax
    jl   fail_args

    mov  argvtab+8(%rip), %rcx
    mov  %rcx, -48(%rbp)
    lea  txtbuf(%rip), %rcx
    call set_buf
    mov  -48(%rbp), %rcx
    call read_all
    test %rax, %rax
    jz   fail_text
    mov  %rdx, -16(%rbp)          # 文本缓冲

    mov  argvtab+16(%rip), %rcx
    mov  %rcx, -48(%rbp)
    lea  frbuf(%rip), %rcx
    call set_buf
    mov  -48(%rbp), %rcx
    call read_all
    test %rax, %rax
    jz   fail_frames
    mov  %rdx, -24(%rbp)          # 帧文件

    mov  (%rdx), %eax
    cmp  $0x50444142, %eax
    jne  fail_head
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
    jz   fail_args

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
    jne  fail_len

    mov  -76(%rbp), %r11d
    xor  %r8d, %r8d
cmp_loop:
    cmp  %r11d, %r8d
    jge  cmp_ok
    movzbl (%rdi,%r8), %eax
    mov  -64(%rbp), %rsi
    movzbl (%rsi,%r8), %r9d
    cmp  %r9d, %eax
    jne  fail_char
    inc  %r8
    jmp  cmp_loop
cmp_ok:
    mov  -64(%rbp), %rax
    add  %rdx, %rax
    movzbl (%rax), %ecx
    test %cl, %cl
    jz   no_adv
    inc  %rax
no_adv:
    mov  %rax, -64(%rbp)
    incl -72(%rbp)
    jmp  row_loop
frame_end:
    mov  -36(%rbp), %ecx
    add  %rcx, -56(%rbp)
    incl -96(%rbp)
    decl -44(%rbp)
    jmp  frame_loop

done:
    lea  msg_ok(%rip), %rcx
    call err_out
    xor  %eax, %eax
    leave
    ret

# 行宽不符：-76 期望 -80 实际 -72 行号
fail_len:
    lea  -320(%rbp), %rdi
    lea  s_frame(%rip), %rsi
    call app_str
    mov  -40(%rbp), %eax
    add  -96(%rbp), %eax
    call app_dec
    lea  s_row(%rip), %rsi
    call app_str
    mov  -72(%rbp), %eax
    call app_dec
    lea  s_len_exp(%rip), %rsi
    call app_str
    mov  -76(%rbp), %eax
    call app_dec
    lea  s_len_got(%rip), %rsi
    call app_str
    mov  -80(%rbp), %eax
    call app_dec
    jmp  fail_nl

# 字符不符：rdi 期望行 r8 列 -64 实际行
fail_char:
    mov  %r8d, -92(%rbp)
    lea  -320(%rbp), %rdi
    lea  s_frame(%rip), %rsi
    call app_str
    mov  -40(%rbp), %eax
    add  -96(%rbp), %eax
    call app_dec
    lea  s_row(%rip), %rsi
    call app_str
    mov  -72(%rbp), %eax
    call app_dec
    lea  s_col(%rip), %rsi
    call app_str
    mov  -92(%rbp), %eax
    call app_dec
    lea  s_exp(%rip), %rsi
    call app_str
    mov  $39, %al
    mov  %al, (%rdi)
    inc  %rdi
    lea  ebuf(%rip), %rax
    mov  -92(%rbp), %ecx
    movzbl (%rax,%rcx), %eax
    mov  %al, (%rdi)
    inc  %rdi
    mov  $39, %al
    mov  %al, (%rdi)
    inc  %rdi
    lea  s_got(%rip), %rsi
    call app_str
    mov  $39, %al
    mov  %al, (%rdi)
    inc  %rdi
    mov  -64(%rbp), %rax
    mov  -92(%rbp), %ecx
    movzbl (%rax,%rcx), %eax
    mov  %al, (%rdi)
    inc  %rdi
    mov  $39, %al
    mov  %al, (%rdi)
    inc  %rdi

fail_nl:
    movb $10, (%rdi)
    inc  %rdi
    movb $0, (%rdi)
    lea  -320(%rbp), %rcx
    call err_out
fail_exit:
    mov  $1, %eax
    leave
    ret

fail_args:
    lea  msg_args(%rip), %rcx
    jmp  fail_msg
fail_text:
    lea  msg_io(%rip), %rcx
    jmp  fail_msg
fail_frames:
    lea  msg_fr(%rip), %rcx
    jmp  fail_msg
fail_head:
    lea  msg_head(%rip), %rcx
fail_msg:
    call err_out
    jmp  fail_exit

# rsi 源（零结尾）-> rdi 前进
app_str:
    movzbl (%rsi), %eax
    test %al, %al
    jz   as_str_end
    mov  %al, (%rdi)
    inc  %rdi
    inc  %rsi
    jmp  app_str
as_str_end:
    ret

# eax 无符号十进制 -> rdi 前进
app_dec:
    mov  %eax, %r8d
    mov  $1000000000, %r9d
    xor  %r10d, %r10d
ad1:
    test %r9d, %r9d
    jz   ad4
    mov  %r8d, %eax
    xor  %edx, %edx
    div  %r9d
    mov  %edx, %r8d
    test %r10d, %r10d
    jnz  ad2
    test %eax, %eax
    jz   ad3
ad2:
    mov  $1, %r10d
    add  $'0', %al
    mov  %al, (%rdi)
    inc  %rdi
ad3:
    mov  %r9d, %eax
    xor  %edx, %edx
    mov  $10, %ecx
    div  %ecx
    mov  %eax, %r9d
    jmp  ad1
ad4:
    test %r10d, %r10d
    jnz  ad5
    movb $'0', (%rdi)
    inc  %rdi
ad5:
    ret

    .include "entry.inc"

    .section .rodata
chars:      .ascii " .*#"
msg_ok:     .asciz "OK\n"
msg_args:   .asciz "FAIL usage: frames_check <out.txt> <frames.bin> <start> <count>\n"
msg_io:     .asciz "FAIL cannot open text file\n"
msg_fr:     .asciz "FAIL cannot open frames file\n"
msg_head:   .asciz "FAIL frames header is not BADP\n"
s_frame:    .asciz "FAIL frame="
s_row:      .asciz " row="
s_col:      .asciz " col="
s_exp:      .asciz " expect="
s_got:      .asciz " got="
s_len_exp:  .asciz " len exp="
s_len_got:  .asciz " got="
    .bss
    .balign 4096
txtbuf: .skip 41943040
frbuf:  .skip 41943040
ebuf:   .skip 4096
