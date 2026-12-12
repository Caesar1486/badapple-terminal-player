; x86_64 Linux 汇编原型：纯系统调用解析 BADP v2 帧数据并把指定帧输出为字符画。
; 仅在云端验证汇编渲染核心；手机端 aarch64 版本见 asm/aarch64/。
; 汇编: nasm -f elf64 -o dump_x86.o badapple_dump.asm
; 链接: ld -static -o badapple_dump_x86 dump_x86.o
; 运行: ./badapple_dump_x86 （在含 data/frames.bin 的目录下；固定输出第 2200 帧）

BITS 64

FRAME  equ 2199            ; 0-based 帧索引，对应 C++ --dump 2200

section .bss
buf     resb 8*1024*1024
line    resb 128

section .rodata
path    db "data/frames.bin",0
magic   db "BADP"
shade   db '#','*','.',' '
failmsg db "open/read failed",10
faillen equ $-failmsg

section .text
global _start

_start:
    ; openat(AT_FDCWD, path, O_RDONLY, 0)
    mov     rdi, -100
    lea     rsi, [path]
    xor     rdx, rdx
    xor     r10, r10
    mov     rax, 257
    syscall
    test    rax, rax
    js      fail
    mov     rbx, rax                 ; fd

    lea     r12, [buf]
.read:
    mov     rax, 0
    mov     rdi, rbx
    mov     rsi, r12
    mov     rdx, 0x100000
    syscall
    test    rax, rax
    jle     .read_done
    add     r12, rax
    jmp     .read
.read_done:
    mov     rax, 3
    mov     rdi, rbx
    syscall

    ; 魔数校验
    mov     eax, [magic]
    cmp     [buf], eax
    jne     fail

    ; 帧头: width@6, height@8, count@10 (LE)
    movzx   r14d, word [buf + 6]     ; w
    movzx   r15d, word [buf + 8]     ; h
    mov     r13, r14
    imul    r13, r15                 ; bpf = w*h

    ; 帧基址 = buf + 14 + FRAME*bpf
    lea     rbp, [buf + 14]
    mov     rax, FRAME
    imul    rax, r13
    add     rbp, rax

    xor     r8, r8                   ; row
.row:
    lea     r10, [line]
    xor     r9, r9                   ; col
    mov     rcx, r8
    imul    rcx, r14
    add     rcx, rbp                 ; 行起始地址
.col:
    movzx   eax, byte [rcx + r9]
    shr     eax, 6
    movzx   eax, byte [shade + rax]
    mov     [r10 + r9], al
    inc     r9
    cmp     r9, r14
    jl      .col
    mov     rdx, r14
    mov     rax, r8
    inc     rax
    cmp     rax, r15
    je      .no_nl
    mov     byte [r10 + r9], 10
    inc     rdx
.no_nl:
    mov     rax, 1
    mov     rdi, 1
    lea     rsi, [line]
    syscall
    inc     r8
    cmp     r8, r15
    jl      .row

    xor     rdi, rdi
    jmp     exit

fail:
    mov     rax, 1
    mov     rdi, 1
    lea     rsi, [failmsg]
    mov     rdx, faillen
    syscall
    mov     rdi, 1

exit:
    mov     rax, 60
    syscall
