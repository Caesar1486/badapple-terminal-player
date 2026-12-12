// aarch64 Android 汇编原型：纯 Linux 系统调用解析 BADP v2 帧数据并输出字符画。
// 注意：本环境无法链接/运行安卓 Bionic 程序，以下源码仅做了汇编链接级检查，
// 真机表现需在 Termux 实测；未通过真机验证前不要当成可用二进制分发。
// 汇编: $NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android24-clang \
//         -nostdlib -static-pie -o badapple_dump_arm64 badapple_dump.S

.equ FRAME, 2199

.section .rodata
path:    .asciz "data/frames.bin"
magic:   .ascii "BADP"
shade:   .ascii "#* ."
failmsg: .asciz "open/read failed\n"

.section .bss
.balign 16
buf:  .skip 8*1024*1024
line: .skip 128

.section .text
.global _start
.type _start, %function

_start:
    // openat(AT_FDCWD, path, O_RDONLY, 0)  x8=56
    mov     x0, #-100
    adrp    x1, path
    add     x1, x1, :lo12:path
    mov     x2, #0
    mov     x3, #0
    mov     x8, #56
    svc     #0
    cmp     x0, #0
    b.lt    fail
    mov     x19, x0                 // fd

    adrp    x20, buf
    add     x20, x20, :lo12:buf
rd_loop:
    mov     x8, #63                 // read
    mov     x0, x19
    mov     x1, x20
    mov     x2, #0x100000
    svc     #0
    cmp     x0, #0
    b.le    rd_done
    add     x20, x20, x0
    b       rd_loop
rd_done:
    mov     x8, #57                 // close
    mov     x0, x19
    svc     #0

    // 魔数校验
    adrp    x10, buf
    add     x10, x10, :lo12:buf
    adrp    x1, magic
    add     x1, x1, :lo12:magic
    ldr     w0, [x1]
    ldr     w1, [x10]
    cmp     w0, w1
    b.ne    fail

    // 帧头: width@6, height@8, count@10
    ldrh    w21, [x10, #6]          // w
    ldrh    w22, [x10, #8]          // h
    mul     x23, x21, x22           // bpf

    adrp    x24, buf
    add     x24, x24, :lo12:buf
    add     x24, x24, #14
    mov     x0, #FRAME
    mul     x0, x0, x23
    add     x24, x24, x0            // 帧基址

    adrp    x11, shade
    add     x11, x11, :lo12:shade

    mov     x25, #0                 // row
row:
    adrp    x27, line
    add     x27, x27, :lo12:line
    mov     x26, #0                 // col
    mul     x9, x25, x21
    add     x9, x24, x9             // 行起始
col:
    ldrb    w10, [x9, x26]
    lsr     w10, w10, #6
    ldrb    w10, [x11, x10]
    strb    w10, [x27, x26]
    add     x26, x26, #1
    cmp     x26, x21
    b.ne    col

    // 末行不带换行；其余行末尾换行
    mov     x0, x25
    add     x0, x0, #1
    cmp     x0, x22
    b.eq    no_nl
    mov     w10, #10
    strb    w10, [x27, x26]
    add     x21, x21, #1
no_nl:
    mov     x8, #64                 // write
    mov     x0, #1
    mov     x1, x27
    mov     x2, x21
    svc     #0

    // 恢复被 +1 破坏的 w（供下一行长度）
    ldrh    w21, [x10, #6]
    add     x25, x25, #1
    cmp     x25, x22
    b.ne    row

    mov     x0, #0
    b       exit

fail:
    mov     x8, #64
    mov     x0, #1
    adrp    x1, failmsg
    add     x1, x1, :lo12:failmsg
    mov     x2, #18
    svc     #0
    mov     x0, #1

exit:
    mov     x8, #93                 // exit
    svc     #0
