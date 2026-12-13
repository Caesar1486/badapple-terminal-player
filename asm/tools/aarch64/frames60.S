// frames60 — 把 BADP v2 帧文件每帧复制一份，生成 60fps 副本（Android aarch64）
// 用法: frames60 [输入] [输出]，默认 data/frames.bin -> data/frames60.bin
// 缓冲按文件实际大小映射，不设固定上限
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
    mov  x8, #56               // openat
    svc  #0
    cmp  x0, #0
    b.lt bad
    mov  x20, x0               // fd
    sub  sp, sp, #256
    mov  x0, x20
    mov  x1, sp
    mov  x8, #80               // fstat
    svc  #0
    cmp  x0, #0
    b.lt bad_fstat
    ldr  x21, [sp, #48]        // st_size
    add  sp, sp, #256
    cbz  x21, bad_close

    mov  x0, #0
    mov  x1, x21
    mov  x2, #3                // PROT_READ|WRITE
    mov  x3, #0x22             // MAP_PRIVATE|ANONYMOUS
    mov  x4, #-1
    mov  x5, #0
    mov  x8, #222              // mmap
    svc  #0
    cmp  x0, #0
    b.lt bad_close
    mov  x22, x0               // 输入缓冲

    mov  x23, #0               // 已读
2:  cmp  x23, x21
    b.hs 3f
    mov  x0, x20
    add  x1, x22, x23
    sub  x2, x21, x23
    mov  x8, #63               // read
    svc  #0
    cmp  x0, #0
    b.le 3f
    add  x23, x23, x0
    b    2b
3:  mov  x0, x20
    mov  x8, #57               // close
    svc  #0
    cmp  x21, #14
    b.lt bad

    ldr  w0, [x22]
    adrp x1, magic
    add  x1, x1, :lo12:magic
    ldr  w1, [x1]
    cmp  w0, w1
    b.ne bad
    ldrh w23, [x22, #6]        // w
    ldrh w24, [x22, #8]        // h
    mul  w25, w23, w24         // 帧字节
    cbz  w25, bad
    ldr  w26, [x22, #10]       // 帧数
    cbz  w26, bad

    ldr  x9, [sp]
    adrp x28, d_out
    add  x28, x28, :lo12:d_out
    cmp  x9, #3
    b.lt 4f
    ldr  x28, [sp, #24]
4:  mov  x0, #0
    mul  w1, w26, w25
    add  x1, x1, x1
    add  x1, x1, #14           // 输出总长
    mov  x27, x1
    mov  x2, #3
    mov  x3, #0x22
    mov  x4, #-1
    mov  x5, #0
    mov  x8, #222
    svc  #0
    cmp  x0, #0
    b.lt bad
    mov  x19, x0               // 输出缓冲

    ldr  w0, [x22]
    str  w0, [x19]
    ldr  w0, [x22, #4]
    str  w0, [x19, #4]
    ldr  w0, [x22, #8]
    str  w0, [x19, #8]
    lsl  w0, w26, #1
    str  w0, [x19, #10]
    add  x19, x19, #14
    add  x22, x22, #14
    mov  w24, w26
5:  mov  x0, x19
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
    subs w24, w24, #1
    b.ne 5b

6:  mov  x0, #-100
    mov  x1, x28
    mov  x2, #577              // O_WRONLY|O_CREAT|O_TRUNC
    mov  x3, #438
    mov  x8, #56
    svc  #0
    cmp  x0, #0
    b.lt bad
    mov  x20, x0
    mov  x1, x19
    sub  x1, x1, x27           // 起点 = 末尾游标 - 总长
    mov  x2, x27
    mov  x8, #64               // write
    svc  #0
    mov  x0, x20
    mov  x8, #57
    svc  #0
    mov  x0, #0
    mov  x8, #93
    svc  #0

bad_fstat:
    add  sp, sp, #256
bad_close:
    mov  x0, x20
    mov  x8, #57
    svc  #0
bad:
    mov  x0, #1
    mov  x8, #93
    svc  #0

memcpy:                        // x0 目标 x1 源 w2 长度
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
    .align 3
outbase: .skip 8
