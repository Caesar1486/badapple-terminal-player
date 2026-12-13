// frames_check — 播放器 --plain 文本 与 BADP 帧逐字符对照，行尾空格忽略（aarch64）
// 用法: frames_check <输出.txt> <帧文件> <起始帧> <帧数>
//   寄存器: x12 帧基址 x13 文本游标 x14 宽 x15 高 x16 每帧字节
//           x17 y  x18 期望行宽  x19 起始帧 x20 帧数 x21 实际行宽
    .text
    .globl _start
_start:
    ldr  x0, [sp]
    cmp  x0, #5
    b.lt Lfail
    ldr  x28, [sp, #16]
    ldr  x29, [sp, #24]
    ldr  x0,  [sp, #32]
    bl   atoi
    mov  x19, x0
    ldr  x0,  [sp, #40]
    bl   atoi
    mov  x20, x0

    mov  x1, x28
    adrp x2, txtbuf
    add  x2, x2, :lo12:txtbuf
    bl   slurp
    mov  x1, x29
    adrp x2, frbuf
    add  x2, x2, :lo12:frbuf
    bl   slurp

    adrp x12, frbuf
    add  x12, x12, :lo12:frbuf
    adrp x0, magic
    add  x0, x0, :lo12:magic
    ldr  w0, [x0]
    ldr  w1, [x12]
    cmp  w1, w0
    b.ne Lfail
    ldrh w14, [x12, #6]
    ldrh w15, [x12, #8]
    mul  w16, w14, w15
    mul  x0, x19, x16
    add  x12, x12, #14
    add  x12, x12, x0

    adrp x13, txtbuf
    add  x13, x13, :lo12:txtbuf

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
    b.ne Lfail
    mov  x8, #0
Lcmp:
    cmp  x8, x18
    b.hs Lcmp_ok
    ldrb w9, [x1, x8]
    ldrb w10, [x6, x8]
    cmp  w9, w10
    b.ne Lfail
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
    sub  x20, x20, #1
    b    Lframe

Ldone:
    adrp x1, msg_ok
    add  x1, x1, :lo12:msg_ok
    mov  x2, #3
    mov  x0, #1
    mov  x8, #64
    svc  #0
    mov  x0, #0
    mov  x8, #93
    svc  #0
Lfail:
    adrp x1, msg_bad
    add  x1, x1, :lo12:msg_bad
    mov  x2, #5
    mov  x0, #1
    mov  x8, #64
    svc  #0
    mov  x0, #1
    mov  x8, #93
    svc  #0

// x1=路径 x2=目标缓冲
slurp:
    mov  x11, x2
    mov  x0, #-100
    mov  x2, #0
    mov  x3, #0
    mov  x8, #56
    svc  #0
    cmp  x0, #0
    b.lt Lfail
    mov  x10, x0
    mov  x9, #0
Lsloop:
    mov  x0, x10
    mov  x1, x11
    add  x1, x1, x9
    mov  x2, #1048576
    mov  x8, #63
    svc  #0
    cmp  x0, #0
    b.le Lsdone
    add  x9, x9, x0
    b    Lsloop
Lsdone:
    mov  x0, x10
    mov  x8, #57
    svc  #0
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
magic:  .word 0x50444142
chars:  .ascii " .*#"
msg_ok: .ascii "OK\n"
msg_bad:.ascii "FAIL\n"
    .bss
    .balign 4096
txtbuf: .skip 41943040
frbuf:  .skip 20971520
ebuf:   .skip 4096
