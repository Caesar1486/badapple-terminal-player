// frames60 — 把 BADP v2 帧文件每帧复制一份，生成 60fps 副本（Android aarch64）
// 用法: frames60 [输入] [输出]，默认 data/frames.bin -> data/frames60.bin
// 退出码: 0 成功；非 0 为参数、IO 或格式错误
    .text
    .globl _start
_start:
    ldr  x9, [sp]              // argc
    adrp x1, d_in
    add  x1, x1, :lo12:d_in
    cmp  x9, #2
    b.lt 1f
    ldr  x1, [sp, #16]
1:  mov  x0, #-100
    mov  x2, #0
    mov  x3, #0
    mov  x8, #56          // openat
    svc  #0
    cmp  x0, #0
    b.lt bad
    mov  x20, x0          // fd
    mov  x21, #0          // 已读
2:  mov  x0, x20
    adrp x1, inbuf
    add  x1, x1, :lo12:inbuf
    add  x1, x1, x21
    mov  x2, #1048576
    mov  x8, #63          // read
    svc  #0
    cmp  x0, #0
    b.le 3f
    add  x21, x21, x0
    b    2b
3:  mov  x0, x20
    mov  x8, #57          // close
    svc  #0
    adrp x22, inbuf
    add  x22, x22, :lo12:inbuf
    ldr  w0, [x22]
    adrp x1, magic
    add  x1, x1, :lo12:magic
    ldr  w1, [x1]
    cmp  w0, w1
    b.ne bad
    ldrh w23, [x22, #6]   // w
    ldrh w24, [x22, #8]   // h
    mul  w25, w23, w24    // 帧字节
    cbz  w25, bad
    ldr  w26, [x22, #10]  // 帧数
    cbz  w26, bad

    adrp x19, outbuf
    add  x19, x19, :lo12:outbuf
    ldr  x0, [x22]
    str  x0, [x19]
    ldr  w0, [x22, #8]
    str  w0, [x19, #8]
    lsl  w0, w26, #1
    str  w0, [x19, #10]
    add  x19, x19, #14
    add  x22, x22, #14
    mov  w27, w26
4:  mov  x0, x19
    mov  x1, x22
    mov  w2, w25
    bl   memcpy
    add  x19, x19, x25
    mov  x0, x19
    mov  x1, x22
    mov  w2, w25
    bl   memcpy
    add  x19, x19, x25
    add  x22, x22, x25
    subs w27, w27, #1
    b.ne 4b

    ldr  x9, [sp]              // argc
    adrp x28, d_out
    add  x28, x28, :lo12:d_out
    cmp  x9, #3
    b.lt 6f
    ldr  x28, [sp, #24]
    b    6f
5:  adrp x28, d_out
    add  x28, x28, :lo12:d_out
6:  mov  x0, #-100
    mov  x1, x28
    mov  x2, #577         // O_WRONLY|O_CREAT|O_TRUNC
    mov  x3, #438
    mov  x8, #56
    svc  #0
    cmp  x0, #0
    b.lt bad
    mov  x20, x0
    mov  x0, x20
    adrp x1, outbuf
    add  x1, x1, :lo12:outbuf
    mul  w2, w26, w25
    lsl  w2, w2, #1
    add  w2, w2, #14
    mov  x8, #64          // write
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

memcpy:                    // x0 目标 x1 源 w2 长度
    mov  x3, #0
7:  cmp  w3, w2
    b.hs 8f
    ldrb w4, [x1, x3]
    strb w4, [x0, x3]
    add  x3, x3, #1
    b    7b
8:  ret

    .section .rodata
magic: .word 0x50444142
d_in:  .asciz "data/frames.bin"
d_out: .asciz "data/frames60.bin"
    .bss
    .align 12
inbuf:  .skip 41943040
outbuf: .skip 83886080
