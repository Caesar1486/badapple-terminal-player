// frames_check — 播放器 --plain 文本与 BADP v2 帧数据逐字符对照，行尾空格忽略（Android aarch64）
// 用法: frames_check <输出.txt> <帧文件> <起始帧> <帧数>
// 输出: 一致打印 OK 并退出 0；不一致打印帧序号、行号、列号和两个字符，退出 1
    .text
    .globl _start
_start:
    ldr  x0, [sp]
    cmp  x0, #5
    b.lt Lfail_args
    ldr  x28, [sp, #16]
    ldr  x29, [sp, #24]
    ldr  x0,  [sp, #32]
    bl   atoi
    mov  x19, x0
    ldr  x0,  [sp, #40]
    bl   atoi
    mov  x20, x0
    mov  x22, #0

    mov  x1, x28
    bl   slurp
    cmp  x0, #0
    b.lt Lfail_text
    mov  x13, x0

    mov  x1, x29
    bl   slurp
    cmp  x0, #0
    b.lt Lfail_frames
    mov  x12, x0
    adrp x0, magic
    add  x0, x0, :lo12:magic
    ldr  w0, [x0]
    ldr  w1, [x12]
    cmp  w1, w0
    b.ne Lfail_head
    ldrh w14, [x12, #6]
    ldrh w15, [x12, #8]
    mul  w16, w14, w15
    mul  x0, x19, x16
    add  x12, x12, #14
    add  x12, x12, x0

Lframe:
    cbz  x20, Ldone
    mov  x17, #0
Lrow:
    cmp  x17, x15
    b.hs Lframe_end
    adrp x1, ebuf
    add  x1, x1, :lo12:ebuf
    mul  x0, x17, x14
    add  x2, x12, x0
    adrp x3, chars
    add  x3, x3, :lo12:chars
    mov  x4, #0
Lgen:
    cmp  x4, x14
    b.hs Lgen_done
    ldrb w5, [x2, x4]
    lsr  w5, w5, #6
    ldrb w5, [x3, x5]
    strb w5, [x1, x4]
    add  x4, x4, #1
    b    Lgen
Lgen_done:
    mov  x18, x14
Letrim:
    cbz  x18, Leready
    sub  x0, x18, #1
    ldrb w5, [x1, x0]
    cmp  w5, #' '
    b.ne Leready
    sub  x18, x18, #1
    b    Letrim
Leready:
    mov  x6, x13
    mov  x21, #0
Lscan:
    ldrb w5, [x6, x21]
    cbz  w5, Lscan_end
    cmp  w5, #'\n'
    b.eq Lscan_end
    add  x21, x21, #1
    b    Lscan
Lscan_end:
    mov  x7, x21
Latrim:
    cbz  x7, Laready
    sub  x0, x7, #1
    ldrb w5, [x6, x0]
    cmp  w5, #' '
    b.ne Laready
    sub  x7, x7, #1
    b    Latrim
Laready:
    cmp  x7, x18
    b.ne Lfail_len
    mov  x8, #0
Lcmp:
    cmp  x8, x18
    b.hs Lcmp_ok
    ldrb w9, [x1, x8]
    ldrb w10, [x6, x8]
    cmp  w9, w10
    b.ne Lfail_char
    add  x8, x8, #1
    b    Lcmp
Lcmp_ok:
    add  x13, x6, x21
    ldrb w5, [x13]
    cbz  w5, Lno_advance
    add  x13, x13, #1
Lno_advance:
    add  x17, x17, #1
    b    Lrow
Lframe_end:
    add  x12, x12, x16
    add  x22, x22, #1
    sub  x20, x20, #1
    b    Lframe

Ldone:
    adrp x1, msg_ok
    add  x1, x1, :lo12:msg_ok
    mov  x2, #msg_ok_len
    bl   Lwr
    mov  x0, #0
    mov  x8, #93
    svc  #0

// 行宽不符：x18 期望 x21 实际 x17 行号
Lfail_len:
    adrp x1, s_frame
    add  x1, x1, :lo12:s_frame
    mov  x2, #s_frame_len
    bl   Lwr
    add  x0, x19, x22
    bl   Prdec
    adrp x1, s_row
    add  x1, x1, :lo12:s_row
    mov  x2, #s_row_len
    bl   Lwr
    mov  x0, x17
    bl   Prdec
    adrp x1, s_len_exp
    add  x1, x1, :lo12:s_len_exp
    mov  x2, #s_len_exp_len
    bl   Lwr
    mov  x0, x18
    bl   Prdec
    adrp x1, s_len_got
    add  x1, x1, :lo12:s_len_got
    mov  x2, #s_len_got_len
    bl   Lwr
    mov  x0, x21
    bl   Prdec
    b    Lfail_nl

// 字符不符：x1 期望行 x6 实际行 x8 列
Lfail_char:
    mov  x23, x1
    mov  x24, x6
    mov  x25, x8
    adrp x1, s_frame
    add  x1, x1, :lo12:s_frame
    mov  x2, #s_frame_len
    bl   Lwr
    add  x0, x19, x22
    bl   Prdec
    adrp x1, s_row
    add  x1, x1, :lo12:s_row
    mov  x2, #s_row_len
    bl   Lwr
    mov  x0, x17
    bl   Prdec
    adrp x1, s_col
    add  x1, x1, :lo12:s_col
    mov  x2, #s_col_len
    bl   Lwr
    mov  x0, x25
    bl   Prdec
    adrp x1, s_exp
    add  x1, x1, :lo12:s_exp
    mov  x2, #s_exp_len
    bl   Lwr
    ldrb w0, [x23, x25]
    bl   Prchr
    adrp x1, s_got
    add  x1, x1, :lo12:s_got
    mov  x2, #s_got_len
    bl   Lwr
    ldrb w0, [x24, x25]
    bl   Prchr

Lfail_nl:
    adrp x1, msg_nl
    add  x1, x1, :lo12:msg_nl
    mov  x2, #msg_nl_len
    bl   Lwr
    mov  x0, #1
    mov  x8, #93
    svc  #0

Lfail_args:
    adrp x1, msg_args
    add  x1, x1, :lo12:msg_args
    mov  x2, #msg_args_len
    b    Lfail_msg
Lfail_text:
    adrp x1, msg_io
    add  x1, x1, :lo12:msg_io
    mov  x2, #msg_io_len
    b    Lfail_msg
Lfail_frames:
    adrp x1, msg_fr
    add  x1, x1, :lo12:msg_fr
    mov  x2, #msg_fr_len
    b    Lfail_msg
Lfail_head:
    adrp x1, msg_head
    add  x1, x1, :lo12:msg_head
    mov  x2, #msg_head_len
Lfail_msg:
    bl   Lwr
    mov  x0, #1
    mov  x8, #93
    svc  #0

// x1 缓冲 x2 长度
Lwr:
    mov  x0, #1
    mov  x8, #64
    svc  #0
    ret

// x0 无符号十进制
Prdec:
    adrp x1, dbuf
    add  x1, x1, :lo12:dbuf
    add  x1, x1, #31
    mov  x9, x0
    mov  x10, #10
    cbz  x9, Lpd_zero
    mov  x11, #0
Lpd_loop:
    udiv x12, x9, x10
    msub x13, x12, x10, x9
    add  x13, x13, #'0'
    sub  x1, x1, #1
    strb w13, [x1]
    add  x11, x11, #1
    mov  x9, x12
    cbnz x9, Lpd_loop
    mov  x2, x11
    b    Lwr
Lpd_zero:
    sub  x1, x1, #1
    mov  w13, #'0'
    strb w13, [x1]
    mov  x2, #1
    b    Lwr

// w0 字符，打成 'c'
Prchr:
    adrp x1, cbuf
    add  x1, x1, :lo12:cbuf
    mov  w9, #39
    strb w9, [x1]
    strb w0, [x1, #1]
    strb w9, [x1, #2]
    mov  x2, #3
    b    Lwr

// x1=路径 -> x0 映射首址（-1 失败），按文件大小分配
slurp:
    sub  sp, sp, #256
    mov  x10, x1
    mov  x0, #-100
    mov  x2, #0
    mov  x3, #0
    mov  x8, #56               // openat
    svc  #0
    cmp  x0, #0
    b.lt Lslurp_fail
    mov  x10, x0               // fd
    mov  x0, x10
    mov  x1, sp
    mov  x8, #80               // fstat
    svc  #0
    cmp  x0, #0
    b.lt Lslurp_close_fail
    ldr  x11, [sp, #48]        // st_size
    cbz  x11, Lslurp_close_fail
    mov  x0, #0
    mov  x1, x11
    mov  x2, #3
    mov  x3, #0x22
    mov  x4, #-1
    mov  x5, #0
    mov  x8, #222              // mmap
    svc  #0
    cmp  x0, #0
    b.lt Lslurp_close_fail
    mov  x9, x0                // 缓冲
    mov  x2, #0                // 已读
Lsloop:
    cmp  x2, x11
    b.hs Lsdone
    mov  x3, x2
    mov  x0, x10
    add  x1, x9, x2
    sub  x2, x11, x2
    mov  x8, #63               // read
    svc  #0
    mov  x2, x3
    cmp  x0, #0
    b.le Lsdone
    add  x2, x2, x0
    b    Lsloop
Lsdone:
    mov  x0, x10
    mov  x8, #57               // close
    svc  #0
    add  sp, sp, #256
    mov  x0, x9
    ret
Lslurp_close_fail:
    mov  x0, x10
    mov  x8, #57
    svc  #0
Lslurp_fail:
    add  sp, sp, #256
    mov  x0, #-1
    ret

atoi:
    mov  x9, x0
    mov  w0, #0
Lai:
    ldrb w2, [x9]
    cmp  w2, #'0'
    b.lo Laret
    cmp  w2, #'9'
    b.hi Laret
    mov  w3, #10
    mul  w0, w0, w3
    sub  w2, w2, #'0'
    add  w0, w0, w2
    add  x9, x9, #1
    b    Lai
Laret:
    ret

    .section .rodata
magic:      .word 0x50444142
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
    .balign 4096
ebuf:   .skip 65536
dbuf:   .skip 64
cbuf:   .skip 8
