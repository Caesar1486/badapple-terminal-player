// frames_pack — 裸灰度帧序列打包成 BADP v2（Android aarch64）
// 用法: frames_pack <裸灰度> <输出> <宽> <高> <帧数>
// 退出码: 0 成功；非 0 为参数、IO 或格式错误
    .text
    .globl _start
_start:
    ldr  x0, [sp]
    cmp  x0, #6
    b.lt bad
    ldr  x1, [sp, #16]
    mov  x0, #-100
    mov  x2, #0
    mov  x3, #0
    mov  x8, #56
    svc  #0
    cmp  x0, #0
    b.lt bad
    mov  x20, x0
    mov  x21, #0
1:  mov  x0, x20
    adrp x1, inbuf
    add  x1, x1, :lo12:inbuf
    add  x1, x1, x21
    mov  x2, #1048576
    mov  x8, #63
    svc  #0
    cmp  x0, #0
    b.le 2f
    add  x21, x21, x0
    b    1b
2:  mov  x0, x20
    mov  x8, #57
    svc  #0

    ldr  x0, [sp, #32]
    bl   atoi
    mov  x23, x0            // w
    ldr  x0, [sp, #40]
    bl   atoi
    mov  x24, x0            // h
    ldr  x0, [sp, #48]
    bl   atoi
    mov  x25, x0            // n

    adrp x19, outbuf
    add  x19, x19, :lo12:outbuf
    adrp x0, magic
    add  x0, x0, :lo12:magic
    ldr  w0, [x0]
    str  w0, [x19]
    mov  w0, #2
    strh w0, [x19, #4]
    strh w23, [x19, #6]
    strh w24, [x19, #8]
    str  w25, [x19, #10]

    mul  x26, x23, x24
    mul  x26, x26, x25      // 总字节
    cbz  x26, bad
    mov  x0, x19
    add  x0, x0, #14
    adrp x1, inbuf
    add  x1, x1, :lo12:inbuf
    mov  x2, x26
    bl   memcpy

    ldr  x1, [sp, #24]
    mov  x0, #-100
    mov  x2, #577
    mov  x3, #438
    mov  x8, #56
    svc  #0
    cmp  x0, #0
    b.lt bad
    mov  x20, x0
    mov  x0, x20
    adrp x1, outbuf
    add  x1, x1, :lo12:outbuf
    add  x2, x26, #14
    mov  x8, #64
    svc  #0
    mov  x0, x20
    mov  x8, #57
    svc  #0
    mov  x0, #0
    mov  x8, #93
    svc  #0
bad:
    mov  x0, #1
    mov  x8, #93
    svc  #0

atoi:
    mov  x9, x0
    mov  w0, #0
a1: ldrb w2, [x9]
    cmp  w2, #'0'
    b.lo a2
    cmp  w2, #'9'
    b.hi a2
    mov  w3, #10
    mul  w0, w0, w3
    sub  w2, w2, #'0'
    add  w0, w0, w2
    add  x9, x9, #1
    b    a1
a2: ret

memcpy:
    mov  x3, #0
5:  cmp  x3, x2
    b.hs 6f
    ldrb w4, [x1, x3]
    strb w4, [x0, x3]
    add  x3, x3, #1
    b    5b
6:  ret

    .section .rodata
magic: .word 0x50444142
    .bss
    .align 12
inbuf:  .skip 20971520
outbuf: .skip 20971536
