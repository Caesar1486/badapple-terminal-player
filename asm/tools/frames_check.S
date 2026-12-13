# frames_check — 播放器 --plain 文本与 BADP v2 帧数据逐字符对照，行尾空格忽略（Linux x86_64）
# 用法: frames_check <输出.txt> <帧文件> <起始帧> <帧数>
# 输出: 一致打印 OK 并退出 0；不一致打印帧序号、行号、列号和两个字符，退出 1
# 文本与帧缓冲按文件大小映射，不设固定上限
    .text
    .globl _start
_start:
    movq  (%rsp), %rax
    cmpq  $5, %rax
    jl    fail_args
    movq  16(%rsp), %r8
    movq  24(%rsp), %r9
    movq  32(%rsp), %r10
    movq  40(%rsp), %r11
    pushq %rbp
    movq  %rsp, %rbp
    subq  $0x80, %rsp
    movq  %r8, -8(%rbp)
    movq  %r9, -16(%rbp)
    movq  %r11, -32(%rbp)
    movq  %r10, %rdi
    call  atoi
    movslq %eax, %rax
    movq  %rax, -24(%rbp)       # 起始帧
    movq  -32(%rbp), %rdi
    call  atoi
    movslq %eax, %rax
    movq  %rax, -32(%rbp)       # 帧数
    testq %rax, %rax
    jz    fail_args

    movq  -8(%rbp), %rdi
    call  slurp
    testq %rax, %rax
    jz    fail_txt
    movq  %rax, %r13            # 文本游标
    movq  -16(%rbp), %rdi
    call  slurp
    testq %rax, %rax
    jz    fail_fr
    movq  %rax, %r12            # 帧数据

    cmpl  $0x50444142, (%r12)
    jne   fail_magic
    movzwl 6(%r12), %r14d       # w
    movzwl 8(%r12), %r15d       # h
    movl  %r14d, %eax
    imull %r15d, %eax
    testl %eax, %eax
    jle   fail_magic
    movl  %eax, -36(%rbp)       # 每帧字节
    movq  -24(%rbp), %rax
    movl  -36(%rbp), %ecx
    imull %eax, %ecx
    movslq %ecx, %rcx
    leaq  14(%r12,%rcx), %r12
    movq  $0, -48(%rbp)         # 当前帧偏移

frame_loop:
    cmpq  $0, -32(%rbp)
    je    done
    xorl  %r10d, %r10d          # 行号
row_loop:
    cmpl  %r15d, %r10d
    jae   frame_end
    leaq  ebuf(%rip), %rdi
    movl  %r10d, %eax
    imull %r14d, %eax
    movslq %eax, %rax
    leaq  (%r12,%rax), %rsi
    leaq  chars(%rip), %rbx
    xorl  %ecx, %ecx
gen:
    cmpl  %r14d, %ecx
    jae   gen_done
    movzbl (%rsi,%rcx), %eax
    shrl  $6, %eax
    movzbl (%rbx,%rax), %eax
    movb  %al, (%rdi,%rcx)
    incl  %ecx
    jmp   gen
gen_done:
    movl  %r14d, %eax
etrim:
    testl %eax, %eax
    jz    eready
    cmpb  $' ', -1(%rdi,%rax)
    jne   eready
    decl  %eax
    jmp   etrim
eready:
    movl  %eax, %r8d            # 期望宽度

    movq  %r13, %rsi            # 实际行
    xorl  %edx, %edx
as_scan:
    movzbl (%rsi,%rdx), %eax
    cmpb  $'\n', %al
    je    as_end
    testb %al, %al
    jz    as_end
    incl  %edx
    jmp   as_scan
as_end:
    movl  %edx, %r9d            # 整行长度（含尾空格）
    movl  %edx, %eax
atrim:
    testl %eax, %eax
    jz    aready
    cmpb  $' ', -1(%rsi,%rax)
    jne   aready
    decl  %eax
    jmp   atrim
aready:
    cmpl  %r8d, %eax
    jne   fail_len
    xorl  %ecx, %ecx
cmp_loop:
    cmpl  %r8d, %ecx
    jae   cmok
    movzbl (%rdi,%rcx), %eax
    cmpb  %al, (%rsi,%rcx)
    jne   fail_char
    incl  %ecx
    jmp   cmp_loop
cmok:
    movl  %r9d, %eax
    leaq  1(%rsi,%rax), %r13
    incl  %r10d
    jmp   row_loop
frame_end:
    movl  -36(%rbp), %eax
    movslq %eax, %rax
    addq  %rax, %r12
    incq  -48(%rbp)
    decq  -32(%rbp)
    jmp   frame_loop

done:
    leaq  msg_ok(%rip), %rsi
    movl  $msg_ok_len, %edx
    call  wr
    xorl  %edi, %edi
    movl  $60, %eax
    syscall

# 行宽不符：r8d 期望，eax 实际，r10d 行号
fail_len:
    movl  %r8d, -56(%rbp)
    movl  %eax, -60(%rbp)
    leaq  s_frame(%rip), %rsi
    movl  $s_frame_len, %edx
    call  wr
    movq  -24(%rbp), %rdi
    addq  -48(%rbp), %rdi
    call  prdec
    leaq  s_row(%rip), %rsi
    movl  $s_row_len, %edx
    call  wr
    movl  %r10d, %edi
    call  prdec
    leaq  s_len_exp(%rip), %rsi
    movl  $s_len_exp_len, %edx
    call  wr
    movl  -56(%rbp), %edi
    call  prdec
    leaq  s_len_got(%rip), %rsi
    movl  $s_len_got_len, %edx
    call  wr
    movl  -60(%rbp), %edi
    call  prdec
    jmp   fail_nl

# 字符不符：rdi 期望行，rsi 实际行，ecx 列，r10d 行号
fail_char:
    movl  %ecx, -56(%rbp)
    movq  %rdi, -64(%rbp)
    movq  %rsi, -72(%rbp)
    movl  %r10d, -76(%rbp)
    leaq  s_frame(%rip), %rsi
    movl  $s_frame_len, %edx
    call  wr
    movq  -24(%rbp), %rdi
    addq  -48(%rbp), %rdi
    call  prdec
    leaq  s_row(%rip), %rsi
    movl  $s_row_len, %edx
    call  wr
    movl  -76(%rbp), %edi
    call  prdec
    leaq  s_col(%rip), %rsi
    movl  $s_col_len, %edx
    call  wr
    movl  -56(%rbp), %edi
    call  prdec
    leaq  s_exp(%rip), %rsi
    movl  $s_exp_len, %edx
    call  wr
    movq  -64(%rbp), %rax
    movl  -56(%rbp), %ecx
    movzbl (%rax,%rcx), %edi
    call  prchr
    leaq  s_got(%rip), %rsi
    movl  $s_got_len, %edx
    call  wr
    movq  -72(%rbp), %rax
    movl  -56(%rbp), %ecx
    movzbl (%rax,%rcx), %edi
    call  prchr

fail_nl:
    leaq  msg_nl(%rip), %rsi
    movl  $msg_nl_len, %edx
    call  wr
fail_exit:
    movl  $1, %edi
    movl  $60, %eax
    syscall

fail_args:
    leaq  msg_args(%rip), %rsi
    movl  $msg_args_len, %edx
    jmp   fail_msg
fail_txt:
    leaq  msg_io(%rip), %rsi
    movl  $msg_io_len, %edx
    jmp   fail_msg
fail_fr:
    leaq  msg_fr(%rip), %rsi
    movl  $msg_fr_len, %edx
    jmp   fail_msg
fail_magic:
    leaq  msg_head(%rip), %rsi
    movl  $msg_head_len, %edx
fail_msg:
    call  wr
    jmp   fail_exit

# rsi 指针，edx 长度
wr:
    movl  $1, %eax
    movl  $1, %edi
    syscall
    ret

# edi 无符号十进制
prdec:
    movq  %rdi, %rax
    leaq  dbuf+31(%rip), %rsi
    xorl  %ecx, %ecx
    movl  $10, %r8d
    testq %rax, %rax
    jnz   pd1
    decq  %rsi
    movb  $'0', (%rsi)
    movl  $1, %ecx
    jmp   pd2
pd1:
    xorl  %edx, %edx
    divq  %r8
    addb  $'0', %dl
    decq  %rsi
    movb  %dl, (%rsi)
    incl  %ecx
    testq %rax, %rax
    jnz   pd1
pd2:
    movl  %ecx, %edx
    jmp   wr

# edi 字符，打成 'c'
prchr:
    leaq  cbuf(%rip), %rsi
    movb  $39, (%rsi)
    movb  %dil, 1(%rsi)
    movb  $39, 2(%rsi)
    movl  $3, %edx
    jmp   wr

# rdi=路径 -> rax=映射首址（失败 0），rdx=大小
slurp:
    pushq %rbx
    pushq %r12
    call  open_size
    testq %rax, %rax
    js    sl_fail
    movl  %eax, %ebx
    testq %rdx, %rdx
    jz    sl_close_fail
    movq  %rdx, %r12
    movq  %rdx, %rdi
    call  map_anon
    testq %rax, %rax
    js    sl_close_fail
    pushq %rax
    xorq  %r8, %r8
sl_loop:
    cmpq  %r12, %r8
    jae   sl_done
    movq  (%rsp), %rsi
    addq  %r8, %rsi
    movl  %ebx, %edi
    movq  %r12, %rdx
    subq  %r8, %rdx
    cmpq  $1048576, %rdx
    jbe   sl_read
    movq  $1048576, %rdx
sl_read:
    xorl  %eax, %eax
    syscall
    testq %rax, %rax
    jle   sl_done
    addq  %rax, %r8
    jmp   sl_loop
sl_done:
    movl  %ebx, %edi
    movl  $3, %eax
    syscall
    popq  %rax
    movq  %r12, %rdx
    popq  %r12
    popq  %rbx
    ret
sl_close_fail:
    movl  %ebx, %edi
    movl  $3, %eax
    syscall
sl_fail:
    xorl  %eax, %eax
    popq  %r12
    popq  %rbx
    ret

# rdi=路径 -> rax=fd（失败 -1），rdx=大小
open_size:
    pushq %rbx
    xorl  %esi, %esi
    movl  $2, %eax
    syscall
    testl %eax, %eax
    js    os_fail
    movl  %eax, %ebx
    subq  $160, %rsp
    movl  %ebx, %edi
    movq  %rsp, %rsi
    movl  $5, %eax              # fstat
    syscall
    testl %eax, %eax
    js    os_fstat_fail
    movq  48(%rsp), %rdx
    addq  $160, %rsp
    movl  %ebx, %eax
    popq  %rbx
    ret
os_fstat_fail:
    addq  $160, %rsp
    movl  %ebx, %edi
    movl  $3, %eax
    syscall
os_fail:
    movq  $-1, %rax
    popq  %rbx
    ret

# rdi=字节数 -> rax=指针（失败为负数）
map_anon:
    movq  %rdi, %rsi
    xorl  %edi, %edi
    movl  $3, %edx
    movl  $0x22, %r10d
    movq  $-1, %r8
    xorl  %r9d, %r9d
    movl  $9, %eax
    syscall
    ret

atoi:
    xorl  %eax, %eax
    xorl  %ecx, %ecx
a1: movzbl (%rdi), %ecx
    cmpb  $'0', %cl
    jb    a2
    cmpb  $'9', %cl
    ja    a2
    imull $10, %eax, %eax
    subl  $'0', %ecx
    addl  %ecx, %eax
    incq  %rdi
    jmp   a1
a2: ret

    .section .rodata
chars:      .ascii " .*#"
msg_ok:     .ascii "OK\n"
.set msg_ok_len, . - msg_ok
msg_nl:     .ascii "\n"
.set msg_nl_len, . - msg_nl
msg_args:   .ascii "FAIL usage: frames_check <out.txt> <frames.bin> <start> <count>\n"
.set msg_args_len, . - msg_args
msg_io:     .ascii "FAIL cannot open text file\n"
.set msg_io_len, . - msg_io
msg_fr:     .ascii "FAIL cannot open frames file\n"
.set msg_fr_len, . - msg_fr
msg_head:   .ascii "FAIL frames header is not BADP\n"
.set msg_head_len, . - msg_head
s_frame:    .ascii "FAIL frame="
.set s_frame_len, . - s_frame
s_row:      .ascii " row="
.set s_row_len, . - s_row
s_col:      .ascii " col="
.set s_col_len, . - s_col
s_exp:      .ascii " expect="
.set s_exp_len, . - s_exp
s_got:      .ascii " got="
.set s_got_len, . - s_got
s_len_exp:  .ascii " len exp="
.set s_len_exp_len, . - s_len_exp
s_len_got:  .ascii " got="
.set s_len_got_len, . - s_len_got
    .bss
    .align 64
ebuf:   .skip 65536
dbuf:   .skip 64
cbuf:   .skip 8
