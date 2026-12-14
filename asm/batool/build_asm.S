.intel_syntax noprefix
.globl _start

.equ SYS_read,    0
.equ SYS_write,   1
.equ SYS_open,    2
.equ SYS_close,   3
.equ SYS_mkdir,  83
.equ SYS_fork,   57
.equ SYS_execve, 59
.equ SYS_exit,   60
.equ SYS_wait4,  61
.equ SYS_getdents64, 217

.set O_RDONLY, 0
.set O_WRONLY, 1
.set O_CREAT,  0100
.set O_TRUNC,  01000

.section .text
_start:
    mov  rbp, rsp
    mov  r12, [rbp]
    lea  r13, [rbp + 8]
    lea  rax, [rbp + 16]
    lea  rax, [rax + r12*8]
    mov  [rip + g_envp], rax

    lea  rdi, [rip + s_build]
    mov  esi, 0755
    mov  eax, SYS_mkdir
    syscall

    lea  rdi, [rip + s_linux]
    cmp  r12, 2
    jl   .Ldispatch
    mov  rdi, [r13 + 8]

.Ldispatch:
    mov  rbx, rdi
    lea  rsi, [rip + s_linux]
    call .Lstreq
    test eax, eax
    jnz  .Lp_linux
    mov  rdi, rbx
    lea  rsi, [rip + s_android_static]
    call .Lstreq
    test eax, eax
    jnz  .Lp_android_static
    mov  rdi, rbx
    lea  rsi, [rip + s_android]
    call .Lstreq
    test eax, eax
    jnz  .Lp_android
    mov  rdi, rbx
    lea  rsi, [rip + s_windows]
    call .Lstreq
    test eax, eax
    jnz  .Lp_windows
    jmp  .Lp_usage

.Lp_linux:
    lea  rdi, [rip + av_as_x86]
    call .Lspawn
    test eax, eax
    jnz  .Lp_fail
    lea  rdi, [rip + av_ld_x86]
    call .Lspawn
    test eax, eax
    jnz  .Lp_fail
    lea  rdi, [rip + s_out_linux]
    call .Lputs
    jmp  .Lp_ok

.Lp_android_static:
    call .Lndk_path
    test rax, rax
    jz   .Lp_nondk
    mov  rbx, rax
    lea  rdi, [rip + b_cc_static]
    mov  rsi, rbx
    call .Lstrcpy
    lea  rdi, [rip + b_cc_static]
    lea  rsi, [rip + s_cc_tail]
    call .Lstrcat
    lea  rdi, [rip + av_cc_static]
    call .Lspawn
    test eax, eax
    jnz  .Lp_fail
    lea  rdi, [rip + s_out_a64s]
    call .Lputs
    jmp  .Lp_ok

.Lp_android:
    call .Lndk_path
    test rax, rax
    jz   .Lp_nondk
    mov  rbx, rax
    lea  rdi, [rip + b_cc]
    mov  rsi, rbx
    call .Lstrcpy
    lea  rdi, [rip + b_cc]
    lea  rsi, [rip + s_cc_tail]
    call .Lstrcat
    call .Lsed_audio
    test eax, eax
    jnz  .Lp_fail
    lea  rdi, [rip + av_cc]
    call .Lspawn
    test eax, eax
    jnz  .Lp_fail
    lea  rdi, [rip + s_out_arm64]
    call .Lputs
    jmp  .Lp_ok

.Lp_windows:
    lea  rdi, [rip + av_win_as]
    call .Lspawn
    test eax, eax
    jnz  .Lp_fail
    lea  rdi, [rip + av_win_ld]
    call .Lspawn
    test eax, eax
    jnz  .Lp_fail
    lea  rdi, [rip + s_out_win]
    call .Lputs
    jmp  .Lp_ok

.Lp_nondk:
    lea  rdi, [rip + s_ndk_err]
    call .Lstrlen
    mov  rdx, rax
    lea  rsi, [rip + s_ndk_err]
    mov  edi, 2
    call .Lwrite
    jmp  .Lp_fail

.Lp_usage:
    lea  rdi, [rip + s_usage]
    call .Lstrlen
    mov  rdx, rax
    lea  rsi, [rip + s_usage]
    mov  edi, 2
    call .Lwrite
.Lp_fail:
    mov  edi, 1
    mov  eax, SYS_exit
    syscall
.Lp_ok:
    xor  edi, edi
    mov  eax, SYS_exit
    syscall

.Lndk_path:
    lea  rdi, [rip + s_env_ndk]
    call .Lgetenv
    test rax, rax
    jnz  .Lndk_done
    call .Lscan_ndk
.Lndk_done:
    ret

.Lscan_ndk:
    push rbx
    push r14
    push r15
    lea  rdi, [rip + s_ndk_dir]
    xor  esi, esi
    mov  eax, SYS_open
    syscall
    test eax, eax
    js   .Lscan_none
    mov  r15d, eax
.Lscan_loop:
    mov  edi, r15d
    lea  rsi, [rip + b_dents]
    mov  edx, 4096
    mov  eax, SYS_getdents64
    syscall
    test eax, eax
    jle  .Lscan_end
    mov  r14d, eax
    xor  ebx, ebx
.Lscan_ent:
    cmp  ebx, r14d
    jae  .Lscan_loop
    lea  rdi, [rip + b_dents]
    add  rdi, rbx
    lea  rsi, [rdi + 19]
    movzx eax, byte ptr [rdi + 18]
    cmp  al, 4
    jne  .Lscan_next
    cmp  byte ptr [rsi], '.'
    je   .Lscan_next
    lea  rdi, [rip + s_ndk_dir]
    call .Lpick_max
.Lscan_next:
    lea  rdi, [rip + b_dents]
    add  rdi, rbx
    movzx eax, word ptr [rdi + 16]
    add  ebx, eax
    jmp  .Lscan_ent
.Lscan_end:
    mov  edi, r15d
    mov  eax, SYS_close
    syscall
    lea  rax, [rip + b_ndk_best]
    cmp  byte ptr [rip + b_ndk_best], 0
    jne  .Lscan_ret
    xor  eax, eax
.Lscan_ret:
    pop  r15
    pop  r14
    pop  rbx
    ret
.Lscan_none:
    xor  eax, eax
    pop  r15
    pop  r14
    pop  rbx
    ret

.Lpick_max:
    push rbx
    push r14
    lea  rdx, [rip + b_ndk_best]
    cmp  byte ptr [rdx], 0
    je   .Lpick_take
    mov  rcx, rdx
.Lpick_cmp:
    mov  al, [rsi]
    mov  ah, [rcx]
    cmp  al, ah
    ja   .Lpick_take
    jb   .Lpick_done
    test al, al
    jz   .Lpick_done
    inc  rsi
    inc  rcx
    jmp  .Lpick_cmp
.Lpick_take:
    mov  r14, rsi
    mov  rsi, rdi
    lea  rdi, [rip + b_ndk_best]
    call .Lstrcpy
    lea  rdi, [rip + b_ndk_best]
    lea  rsi, [rip + s_slash]
    call .Lstrcat
    lea  rdi, [rip + b_ndk_best]
    mov  rsi, r14
    call .Lstrcat
.Lpick_done:
    pop  r14
    pop  rbx
    ret

.Lsed_audio:
    push rbx
    push r14
    push r15
    lea  rdi, [rip + s_a64_src]
    xor  esi, esi
    mov  eax, SYS_open
    syscall
    test eax, eax
    js   .Lsed_err
    mov  ebx, eax
    xor  r14d, r14d
.Lsed_read:
    mov  edi, ebx
    lea  rsi, [rip + b_src]
    add  rsi, r14
    mov  edx, 65536
    sub  rdx, r14
    jz   .Lsed_rdone
    mov  eax, SYS_read
    syscall
    test eax, eax
    jle  .Lsed_rdone
    add  r14, rax
    jmp  .Lsed_read
.Lsed_rdone:
    mov  edi, ebx
    mov  eax, SYS_close
    syscall
    mov  r8, r14
    lea  rdi, [rip + b_src]
    lea  rsi, [rip + s_with_audio]
    mov  edx, 18
.Lsed_find:
    cmp  r8, rdx
    jb   .Lsed_write
    xor  ecx, ecx
.Lsed_cmp:
    cmp  ecx, edx
    jae  .Lsed_hit
    mov  al, [rdi + rcx]
    mov  ah, [rsi + rcx]
    cmp  al, ah
    jne  .Lsed_shift
    inc  ecx
    jmp  .Lsed_cmp
.Lsed_shift:
    inc  rdi
    dec  r8
    jmp  .Lsed_find
.Lsed_hit:
    mov  byte ptr [rdi + 17], '1'
.Lsed_write:
    lea  rdi, [rip + s_audio_s]
    mov  esi, O_WRONLY + O_CREAT + O_TRUNC
    mov  edx, 0644
    mov  eax, SYS_open
    syscall
    test eax, eax
    js   .Lsed_err
    mov  ebx, eax
    xor  r15d, r15d
.Lsed_wloop:
    cmp  r15, r14
    jae  .Lsed_wdone
    mov  edi, ebx
    lea  rsi, [rip + b_src]
    add  rsi, r15
    mov  rdx, r14
    sub  rdx, r15
    mov  eax, SYS_write
    syscall
    test eax, eax
    jle  .Lsed_err_close
    add  r15, rax
    jmp  .Lsed_wloop
.Lsed_wdone:
    mov  edi, ebx
    mov  eax, SYS_close
    syscall
    xor  eax, eax
    pop  r15
    pop  r14
    pop  rbx
    ret
.Lsed_err_close:
    mov  edi, ebx
    mov  eax, SYS_close
    syscall
.Lsed_err:
    mov  eax, 1
    pop  r15
    pop  r14
    pop  rbx
    ret

.Lspawn:
    push rbx
    mov  rbx, rdi
    mov  eax, SYS_fork
    syscall
    test eax, eax
    js   .Lspawn_bad
    jnz  .Lspawn_parent
    mov  rdi, rbx
    call .Lexecvp
    mov  edi, 127
    mov  eax, SYS_exit
    syscall
.Lspawn_parent:
    mov  r12d, eax
.Lspawn_wait:
    lea  rsi, [rip + g_status]
    mov  edi, r12d
    xor  edx, edx
    xor  r10d, r10d
    mov  eax, SYS_wait4
    syscall
    cmp  eax, r12d
    jne  .Lspawn_wait
    mov  eax, [rip + g_status]
    test eax, eax
    jnz  .Lspawn_bad
    xor  eax, eax
    pop  rbx
    ret
.Lspawn_bad:
    mov  eax, 1
    pop  rbx
    ret

.Lexecvp:
    push rbx
    push r14
    mov  rbx, rdi
    mov  rdi, [rbx]
    mov  rcx, rdi
.Lexec_slash:
    mov  al, [rcx]
    test al, al
    jz   .Lexec_path
    cmp  al, '/'
    je   .Lexec_direct
    inc  rcx
    jmp  .Lexec_slash
.Lexec_path:
    lea  rdi, [rip + s_env_path]
    call .Lgetenv
    test rax, rax
    jnz  .Lexec_have_path
    lea  rax, [rip + s_path_default]
.Lexec_have_path:
    mov  r14, rax
.Lexec_seg:
    lea  rdi, [rip + b_exec]
    mov  [rip + g_exec_base], rdi
    mov  cl, [r14]
    test cl, cl
    jz   .Lexec_fail
.Lexec_copy:
    mov  cl, [r14]
    test cl, cl
    jz   .Lexec_seg_end
    cmp  cl, ':'
    je   .Lexec_seg_colon
    mov  [rdi], cl
    inc  rdi
    inc  r14
    jmp  .Lexec_copy
.Lexec_seg_colon:
    inc  r14
.Lexec_seg_end:
    cmp  rdi, [rip + g_exec_base]
    jne  .Lexec_add_slash
    mov  byte ptr [rdi], '.'
    inc  rdi
.Lexec_add_slash:
    mov  byte ptr [rdi], '/'
    inc  rdi
    mov  rsi, [rbx]
.Lexec_name:
    mov  cl, [rsi]
    mov  [rdi], cl
    inc  rdi
    inc  rsi
    test cl, cl
    jnz  .Lexec_name
    lea  rdi, [rip + b_exec]
    mov  rsi, rbx
    mov  rdx, [rip + g_envp]
    mov  eax, SYS_execve
    syscall
    jmp  .Lexec_seg
.Lexec_direct:
    mov  rdi, [rbx]
    mov  rsi, rbx
    mov  rdx, [rip + g_envp]
    mov  eax, SYS_execve
    syscall
.Lexec_fail:
    pop  r14
    pop  rbx
    ret

.Lgetenv:
    push rdi
    mov  rsi, [rip + g_envp]
.Lgetenv_loop:
    mov  rax, [rsi]
    test rax, rax
    jz   .Lgetenv_none
    mov  rdi, [rsp]
    mov  rcx, rax
.Lgetenv_cmp:
    mov  dl, [rdi]
    test dl, dl
    jz   .Lgetenv_eq
    mov  al, [rcx]
    cmp  dl, al
    jne  .Lgetenv_next
    inc  rdi
    inc  rcx
    jmp  .Lgetenv_cmp
.Lgetenv_eq:
    cmp  byte ptr [rcx], '='
    jne  .Lgetenv_next
    lea  rax, [rcx + 1]
    pop  rdi
    ret
.Lgetenv_next:
    add  rsi, 8
    jmp  .Lgetenv_loop
.Lgetenv_none:
    pop  rdi
    xor  eax, eax
    ret

.Lstrcpy:
.Lstrcpy_loop:
    mov  al, [rsi]
    mov  [rdi], al
    inc  rsi
    inc  rdi
    test al, al
    jnz  .Lstrcpy_loop
    ret

.Lstrcat:
    push rsi
.Lstrcat_seek:
    cmp  byte ptr [rdi], 0
    je   .Lstrcat_copy
    inc  rdi
    jmp  .Lstrcat_seek
.Lstrcat_copy:
    pop  rsi
    call .Lstrcpy
    ret

.Lputs:
    push rdi
    call .Lstrlen
    mov  rdx, rax
    pop  rsi
    mov  edi, 1
    call .Lwrite
    lea  rsi, [rip + s_nl]
    mov  edx, 1
    mov  edi, 1
    call .Lwrite
    ret

.Lstrlen:
    xor  eax, eax
.Lstrlen_loop:
    cmp  byte ptr [rdi + rax], 0
    je   .Lstrlen_done
    inc  rax
    jmp  .Lstrlen_loop
.Lstrlen_done:
    ret

.Lwrite:
    mov  eax, SYS_write
    syscall
    ret

.Lstreq:
    xor  eax, eax
.Lstreq_loop:
    mov  cl, [rdi + rax]
    mov  dl, [rsi + rax]
    cmp  cl, dl
    jne  .Lstreq_no
    test cl, cl
    jz   .Lstreq_yes
    inc  rax
    jmp  .Lstreq_loop
.Lstreq_yes:
    mov  eax, 1
    ret
.Lstreq_no:
    xor  eax, eax
    ret

.section .rodata
s_linux:          .asciz "linux"
s_android:        .asciz "android"
s_android_static: .asciz "android-static"
s_windows:        .asciz "windows"
s_build:          .asciz "build"
s_nl:             .byte 10,0
s_env_ndk:        .asciz "ANDROID_NDK"
s_env_path:       .asciz "PATH"
s_path_default:   .asciz "/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
s_ndk_dir:        .asciz "/usr/local/lib/android/sdk/ndk"
s_cc_tail:        .asciz "/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android26-clang"
s_ndk_err:        .asciz "设置 ANDROID_NDK 指向 NDK 目录\n"
s_usage:          .asciz "用法: batool build_asm [linux|android|android-static|windows]\n"
s_out_linux:      .asciz "build/badapple_asm"
s_out_arm64:      .asciz "build/badapple_arm64"
s_out_a64s:       .asciz "build/badapple_arm64_static"
s_out_win:        .asciz "build/badapple.exe"
s_x86_src:        .asciz "asm/x86_64/badapple.S"
s_a64_src:        .asciz "asm/aarch64/badapple.S"
s_win_src:        .asciz "asm/win64/badapple.S"
s_linux_o:        .asciz "build/badapple_linux.o"
s_linux_bin:      .asciz "build/badapple_asm"
s_win_o:          .asciz "build/badapple_win.o"
s_win_exe:        .asciz "build/badapple.exe"
s_audio_s:        .asciz "build/badapple_audio.s"
s_with_audio:     .ascii ".set WITH_AUDIO, 0"
s_slash:          .asciz "/"

s_as:      .asciz "as"
s_ld:      .asciz "ld"
s_dash64:  .asciz "--64"
s_dash_o:  .asciz "-o"
s_dash_s:  .asciz "-s"
s_dyn:     .asciz "-dynamic-linker"
s_dynpath: .asciz "/lib64/ld-linux-x86-64.so.2"
s_dash_L:  .asciz "-L"
s_libpath: .asciz "/usr/lib/x86_64-linux-gnu"
s_lasound: .asciz "-lasound"
s_nostdlib: .asciz "-nostdlib"
s_fpie:    .asciz "-fPIE"
s_pie:     .asciz "-pie"
s_staticpie: .asciz "-static-pie"
s_O2:      .asciz "-O2"
s_laaudio: .asciz "-laaudio"
s_win_as:  .asciz "x86_64-w64-mingw32-as"
s_win_ld:  .asciz "x86_64-w64-mingw32-ld"
s_nots:    .asciz "--no-insert-timestamp"
s_dash_e:  .asciz "-e"
s_start:   .asciz "_start"
s_subsys:  .asciz "--subsystem"
s_console: .asciz "console"
s_mingwlib: .asciz "/usr/x86_64-w64-mingw32/lib"
s_k32:     .asciz "-lkernel32"
s_winmm:   .asciz "-lwinmm"

av_as_x86:  .quad s_as, s_dash64, s_dash_o, s_linux_o, s_x86_src, 0
av_ld_x86:  .quad s_ld, s_dash_s, s_dash_o, s_linux_bin, s_linux_o, s_dyn, s_dynpath, s_dash_L, s_libpath, s_lasound, 0
av_cc_static: .quad b_cc_static, s_nostdlib, s_staticpie, s_dash_s, s_O2, s_dash_o, s_out_a64s, s_a64_src, 0
av_cc:      .quad b_cc, s_nostdlib, s_fpie, s_pie, s_dash_s, s_O2, s_dash_o, s_out_arm64, s_audio_s, s_laaudio, 0
av_win_as:  .quad s_win_as, s_dash64, s_dash_o, s_win_o, s_win_src, 0
av_win_ld:  .quad s_win_ld, s_dash_s, s_nots, s_dash_o, s_win_exe, s_win_o, s_dash_e, s_start, s_subsys, s_console, s_dash_L, s_mingwlib, s_k32, s_winmm, 0

.section .bss
.align 8
g_envp:    .skip 8
g_status:  .skip 8
g_exec_base: .skip 8
b_dents:   .skip 4096
b_ndk_best: .skip 512
b_cc:      .skip 512
b_cc_static: .skip 512
b_exec:    .skip 1024
b_src:     .skip 65536