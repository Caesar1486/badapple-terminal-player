// frames_pack — 裸灰度帧序列打包成 BADP v2（Android aarch64）
// 用法: frames_pack <裸灰度> <输出> <宽> <高> <帧数>
// 缓冲按输入文件大小与输出总长映射，不设固定上限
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
    mov  x8, #56               // openat
    svc  #0
    cmp  x0, #0
    b.lt bad
    mov  x20, x0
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
    mov  x2, #3
    mov  x3, #0x22
    mov  x4, #-1
    mov  x5, #0
    mov  x8, #222              // mmap
    svc  #0
    cmp  x0, #0
    b.lt bad_close
    mov  x22, x0               // 输入缓冲
    mov  x23, #0
1:  cmp  x23, x21
    b.hs 2f
    mov  x0, x20
    add  x1, x22, x23
    sub  x2, x21, x23
    mov  x8, #63               // read
    svc  #0
    cmp  x0, #0
    b.le 2f
    add  x23, x23, x0
    b    1b
2:  mov  x0, x20
    mov  x8, #57               // close
    svc  #0

    ldr  x0, [sp, #32]
    bl   atoi
    mov  x24, x0               // w
    ldr  x0, [sp, #40]
    bl   atoi
    mov  x25, x0               // h
    ldr  x0, [sp, #48]
    bl   atoi
    mov  x26, x0               // n
    mul  x27, x24, x25
    mul  x27, x27, x26         // 总字节
    cbz  x27, bad
    add  x28, x27, #14         // 输出总长

    mov  x0, #0
    mov  x1, x28
    mov  x2, #3
    mov  x3, #0x22
    mov  x4, #-1
    mov  x5, #0
    mov  x8, #222
    svc  #0
    cmp  x0, #0
    b.lt bad
    mov  x19, x0               // 输出缓冲

    adrp x0, magic
    add  x0, x0, :lo12:magic
    ldr  w0, [x0]
    str  w0, [x19]
    mov  w0, #2
    strh w0, [x19, #4]
    strh w24, [x19, #6]
    strh w25, [x19, #8]
    str  w26, [x19, #10]
    mov  x0, x19
    add  x0, x0, #14
    mov  x1, x22
    mov  x2, x27
    bl   memcpy

    mov  x0, #-100
    ldr  x1, [sp, #24]
    mov  x2, #577              // O_WRONLY|O_CREAT|O_TRUNC
    mov  x3, #438
    mov  x8, #56
    svc  #0
    cmp  x0, #0
    b.lt bad
    mov  x20, x0
    mov  x0, x20
    mov  x1, x19
    mov  x2, x28
    mov  x8, #64               // write
    svc  #0
    cmp  x0, #0
    b.lt bad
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
