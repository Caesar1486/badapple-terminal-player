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
    mov  [rip + g_argc], r12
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
    lea  rsi, [rip + s_cmd_tools]
    call .Lstreq
    test eax, eax
    jnz  .Lbt_dispatch
    mov  rdi, rbx
    lea  rsi, [rip + s_cmd_fetch]
    call .Lstreq
    test eax, eax
    jnz  .Lfa
    mov  rdi, rbx
    lea  rsi, [rip + s_cmd_pkg]
    call .Lstreq
    test eax, eax
    jnz  .Lpkg
    mov  rdi, rbx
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


.Lbt_dispatch:
    cmp  qword ptr [rip + g_argc], 3
    jl   .Lbt_default
    mov  rdi, [r13 + 16]
    lea  rsi, [rip + s_linux]
    call .Lstreq
    test eax, eax
    jnz  .Lbt_do_linux
    mov  rdi, [r13 + 16]
    lea  rsi, [rip + s_android]
    call .Lstreq
    test eax, eax
    jnz  .Lbt_do_android
    mov  rdi, [r13 + 16]
    lea  rsi, [rip + s_windows]
    call .Lstreq
    test eax, eax
    jnz  .Lbt_do_windows
    mov  rdi, [r13 + 16]
    lea  rsi, [rip + s_all]
    call .Lstreq
    test eax, eax
    jnz  .Lbt_all
    lea  rdi, [rip + s_bt_usage]
    call .Lputs
    mov  edi, 2
    mov  eax, SYS_exit
    syscall
.Lbt_default:
    jmp  .Lbt_all
.Lbt_do_linux:
    call .Lbt_linux
    test eax, eax
    jnz  .Lp_fail
    jmp  .Lp_ok
.Lbt_do_android:
    call .Lbt_android
    test eax, eax
    jnz  .Lp_fail
    jmp  .Lp_ok
.Lbt_do_windows:
    call .Lbt_windows
    test eax, eax
    jnz  .Lp_fail
    jmp  .Lp_ok

.Lbt_all:
    call .Lbt_linux
    test eax, eax
    jnz  .Lp_fail
    call .Lbt_android
    call .Lbt_windows
    jmp  .Lp_ok

.Lbt_linux:
    lea  rdi, [rip + s_dir_tools]
    lea  rsi, [rip + s_sfx]
    lea  rdx, [rip + .Lcb_bt_linux]
    call .Lwalk
    ret

.Lcb_bt_linux:
    push rbx
    push r14
    mov  rbx, rdi
    mov  r14, rsi
    lea  rdi, [rip + b_obj]
    lea  rsi, [rip + s_build_slash]
    call .Lstrcpy
    lea  rdi, [rip + b_obj]
    mov  rsi, r14
    call .Lstrcat
    lea  rdi, [rip + b_obj]
    lea  rsi, [rip + s_dot_o]
    call .Lstrcat
    lea  rdi, [rip + b_bin]
    lea  rsi, [rip + s_build_slash]
    call .Lstrcpy
    lea  rdi, [rip + b_bin]
    mov  rsi, r14
    call .Lstrcat
    lea  rsi, [rip + s_as]
    mov  [rip + b_av0], rsi
    lea  rsi, [rip + s_dash64]
    mov  [rip + b_av1], rsi
    lea  rsi, [rip + s_dash_o]
    mov  [rip + b_av2], rsi
    lea  rsi, [rip + b_obj]
    mov  [rip + b_av3], rsi
    mov  [rip + b_av4], rbx
    mov  qword ptr [rip + b_av5], 0
    lea  rdi, [rip + b_av0]
    call .Lspawn
    test eax, eax
    jnz  .Lcb_bt_fail
    lea  rsi, [rip + s_ld]
    mov  [rip + b_av0], rsi
    lea  rsi, [rip + s_dash_s2]
    mov  [rip + b_av1], rsi
    lea  rsi, [rip + s_dash_o]
    mov  [rip + b_av2], rsi
    lea  rsi, [rip + b_bin]
    mov  [rip + b_av3], rsi
    lea  rsi, [rip + b_obj]
    mov  [rip + b_av4], rsi
    mov  qword ptr [rip + b_av5], 0
    lea  rdi, [rip + b_av0]
    call .Lspawn
    test eax, eax
    jnz  .Lcb_bt_fail
    lea  rdi, [rip + b_bin]
    call .Lputs
    xor  eax, eax
    pop  r14
    pop  rbx
    ret
.Lcb_bt_fail:
    mov  eax, 1
    pop  r14
    pop  rbx
    ret

.Lbt_android:
    call .Lfind_cc
    test rax, rax
    jz   .Lbt_no_cc
    lea  rdi, [rip + b_ccpath]
    mov  rsi, rax
    call .Lstrcpy
    lea  rdi, [rip + s_build_tools]
    mov  esi, 0755
    mov  eax, SYS_mkdir
    syscall
    lea  rdi, [rip + s_build_tools]
    mov  esi, 0755
    mov  eax, SYS_mkdir
    syscall
    lea  rdi, [rip + s_dir_a64]
    mov  esi, 0755
    mov  eax, SYS_mkdir
    syscall
    lea  rdi, [rip + s_dir_a64_src]
    lea  rsi, [rip + s_sfx]
    lea  rdx, [rip + .Lcb_bt_android]
    call .Lwalk
    ret
.Lbt_no_cc:
    lea  rdi, [rip + s_no_cc]
    call .Lputs
    mov  eax, 1
    ret

.Lfind_cc:
    lea  rdi, [rip + s_env_cc]
    call .Lgetenv
    test rax, rax
    jnz  .Lfind_cc_done
    lea  rdi, [rip + s_env_ndkh]
    call .Lgetenv
    test rax, rax
    jnz  .Lfind_cc_have
    lea  rdi, [rip + s_env_ndk]
    call .Lgetenv
    test rax, rax
    jz   .Lfind_cc_none
.Lfind_cc_have:
    lea  rdi, [rip + b_ccpath]
    mov  rsi, rax
    call .Lstrcpy
    lea  rdi, [rip + b_ccpath]
    lea  rsi, [rip + s_cc_tail21]
    call .Lstrcat
    lea  rax, [rip + b_ccpath]
    ret
.Lfind_cc_none:
    xor  eax, eax
.Lfind_cc_done:
    ret

.Lcb_bt_android:
    push rbx
    push r14
    mov  r14, rsi
    mov  rbx, rdi
    lea  rdi, [rip + b_bin]
    lea  rsi, [rip + s_dir_a64_out]
    call .Lstrcpy
    lea  rdi, [rip + b_bin]
    mov  rsi, r14
    call .Lstrcat
    lea  rsi, [rip + b_ccpath]
    mov  [rip + b_av0], rsi
    lea  rsi, [rip + s_static]
    mov  [rip + b_av1], rsi
    lea  rsi, [rip + s_nostdlib]
    mov  [rip + b_av2], rsi
    lea  rsi, [rip + s_dash_s2]
    mov  [rip + b_av3], rsi
    lea  rsi, [rip + s_O2]
    mov  [rip + b_av4], rsi
    lea  rsi, [rip + s_dash_o]
    mov  [rip + b_av5], rsi
    lea  rsi, [rip + b_bin]
    mov  [rip + b_av6], rsi
    mov  [rip + b_av7], rbx
    mov  qword ptr [rip + b_av8], 0
    lea  rdi, [rip + b_av0]
    call .Lspawn
    test eax, eax
    jnz  .Lcb_bt_fail
    lea  rdi, [rip + b_bin]
    call .Lputs
    xor  eax, eax
    pop  r14
    pop  rbx
    ret

.Lbt_windows:
    lea  rdi, [rip + s_build_tools]
    mov  esi, 0755
    mov  eax, SYS_mkdir
    syscall
    lea  rdi, [rip + s_dir_win]
    mov  esi, 0755
    mov  eax, SYS_mkdir
    syscall
    lea  rdi, [rip + s_dir_win_src]
    lea  rsi, [rip + s_sfx]
    lea  rdx, [rip + .Lcb_bt_win]
    call .Lwalk
    ret

.Lcb_bt_win:
    push rbx
    push r14
    mov  r14, rsi
    mov  rbx, rdi
    lea  rdi, [rip + b_obj]
    lea  rsi, [rip + s_dir_win_out]
    call .Lstrcpy
    lea  rdi, [rip + b_obj]
    mov  rsi, r14
    call .Lstrcat
    lea  rdi, [rip + b_obj]
    lea  rsi, [rip + s_dot_o]
    call .Lstrcat
    lea  rdi, [rip + b_bin]
    lea  rsi, [rip + s_dir_win_out]
    call .Lstrcpy
    lea  rdi, [rip + b_bin]
    mov  rsi, r14
    call .Lstrcat
    lea  rdi, [rip + b_bin]
    lea  rsi, [rip + s_dot_exe]
    call .Lstrcat
    call .Lpick_win_as
    mov  [rip + b_av0], rax
    lea  rsi, [rip + s_dash64]
    mov  [rip + b_av1], rsi
    lea  rsi, [rip + s_dash_I]
    mov  [rip + b_av2], rsi
    lea  rsi, [rip + s_dir_win_src]
    mov  [rip + b_av3], rsi
    lea  rsi, [rip + s_dash_o]
    mov  [rip + b_av4], rsi
    lea  rsi, [rip + b_obj]
    mov  [rip + b_av5], rsi
    mov  [rip + b_av6], rbx
    mov  qword ptr [rip + b_av7], 0
    lea  rdi, [rip + b_av0]
    call .Lspawn
    test eax, eax
    jnz  .Lcb_bt_fail
    lea  rdi, [rip + s_mingwlib]
    call .Ldir_exists
    test eax, eax
    jz   .Lcb_bt_win_obj
    call .Lpick_win_ld
    test rax, rax
    jz   .Lcb_bt_win_obj
    mov  [rip + b_av0], rax
    lea  rsi, [rip + s_dash_o]
    mov  [rip + b_av1], rsi
    lea  rsi, [rip + b_bin]
    mov  [rip + b_av2], rsi
    lea  rsi, [rip + b_obj]
    mov  [rip + b_av3], rsi
    lea  rsi, [rip + s_dash_e]
    mov  [rip + b_av4], rsi
    lea  rsi, [rip + s_start]
    mov  [rip + b_av5], rsi
    lea  rsi, [rip + s_subsys]
    mov  [rip + b_av6], rsi
    lea  rsi, [rip + s_console]
    mov  [rip + b_av7], rsi
    lea  rsi, [rip + s_dash_L]
    mov  [rip + b_av8], rsi
    lea  rsi, [rip + s_mingwlib]
    mov  [rip + b_av9], rsi
    lea  rsi, [rip + s_k32]
    mov  [rip + b_av10], rsi
    mov  qword ptr [rip + b_av11], 0
    lea  rdi, [rip + b_av0]
    call .Lspawn
    test eax, eax
    jnz  .Lcb_bt_fail
    lea  rdi, [rip + b_bin]
    call .Lputs
    xor  eax, eax
    pop  r14
    pop  rbx
    ret
.Lcb_bt_win_obj:
    mov  rdi, [rsp + 8]
    mov  eax, 87
    syscall
    lea  rdi, [rip + b_obj]
    call .Lputs
    xor  eax, eax
    pop  r14
    pop  rbx
    ret

.Lpick_win_as:
    lea  rdi, [rip + s_win_as]
    call .Lexists
    test eax, eax
    jz   .Lpick_win_as_plain
    lea  rax, [rip + s_win_as]
    ret
.Lpick_win_as_plain:
    lea  rax, [rip + s_as]
    ret

.Lpick_win_ld:
    lea  rdi, [rip + s_win_ld]
    call .Lexists
    test eax, eax
    jz   .Lpick_win_ld_none
    lea  rax, [rip + s_win_ld]
    ret
.Lpick_win_ld_none:
    lea  rdi, [rip + s_ld]
    call .Lexists
    test eax, eax
    jz   .Lpick_win_ld_zero
    lea  rax, [rip + s_ld]
    ret
.Lpick_win_ld_zero:
    xor  eax, eax
    ret

.Lexists:
    push rbx
    mov  rbx, rdi
    mov  rdi, rbx
    call .Lfind_in_path
    test rax, rax
    jz   .Lexists_no
    mov  eax, 1
    pop  rbx
    ret
.Lexists_no:
    xor  eax, eax
    pop  rbx
    ret

.Lfind_in_path:
    push rbx
    push r14
    mov  r14, rdi
    mov  rcx, rdi
.Lfind_slash:
    mov  al, [rcx]
    test al, al
    jz   .Lfind_search
    cmp  al, '/'
    je   .Lfind_direct
    inc  rcx
    jmp  .Lfind_slash
.Lfind_direct:
    mov  rdi, r14
    xor  esi, esi
    mov  eax, 21
    syscall
    test eax, eax
    jnz  .Lfind_none
    mov  rax, r14
    jmp  .Lfind_out
.Lfind_search:
    lea  rdi, [rip + s_env_path]
    call .Lgetenv
    test rax, rax
    jnz  .Lfind_have
    lea  rax, [rip + s_path_default]
.Lfind_have:
    mov  rbx, rax
.Lfind_seg:
    lea  rdi, [rip + b_exec]
    mov  [rip + g_exec_base], rdi
    mov  cl, [rbx]
    test cl, cl
    jz   .Lfind_none
.Lfind_copy:
    mov  cl, [rbx]
    test cl, cl
    jz   .Lfind_copy_end
    cmp  cl, ':'
    je   .Lfind_colon
    mov  [rdi], cl
    inc  rdi
    inc  rbx
    jmp  .Lfind_copy
.Lfind_colon:
    inc  rbx
.Lfind_copy_end:
    lea  rax, [rip + b_exec]
    cmp  rdi, rax
    jne  .Lfind_slash2
    mov  byte ptr [rdi], '.'
    inc  rdi
.Lfind_slash2:
    mov  byte ptr [rdi], '/'
    inc  rdi
    mov  rsi, r14
.Lfind_name:
    mov  cl, [rsi]
    mov  [rdi], cl
    inc  rdi
    inc  rsi
    test cl, cl
    jnz  .Lfind_name
    lea  rdi, [rip + b_exec]
    xor  esi, esi
    mov  eax, 21
    syscall
    test eax, eax
    jz   .Lfind_hit
    jmp  .Lfind_seg
.Lfind_hit:
    lea  rax, [rip + b_exec]
    jmp  .Lfind_out
.Lfind_none:
    xor  eax, eax
.Lfind_out:
    pop  r14
    pop  rbx
    ret

.Ldir_exists:
    push rbx
    mov  rbx, rdi
    mov  rdi, rbx
    lea  rsi, [rip + b_stat]
    mov  eax, 4
    syscall
    test eax, eax
    jnz  .Ldir_no
    mov  eax, 1
    pop  rbx
    ret
.Ldir_no:
    xor  eax, eax
    pop  rbx
    ret

.Lwalk:
    push rbx
    push r14
    push r15
    mov  [rip + g_dirname], rdi
    mov  r14, rsi
    mov  r15, rdx
    xor  esi, esi
    mov  eax, SYS_open
    syscall
    test eax, eax
    js   .Lwalk_none
    mov  [rip + g_dirfd], eax
.Lwalk_more:
    mov  edi, [rip + g_dirfd]
    lea  rsi, [rip + b_dents]
    mov  edx, 4096
    mov  eax, SYS_getdents64
    syscall
    test eax, eax
    jle  .Lwalk_end
    mov  [rip + g_dlen], eax
    mov  qword ptr [rip + g_dpos], 0
.Lwalk_ent:
    mov  rbx, [rip + g_dpos]
    cmp  ebx, [rip + g_dlen]
    jae  .Lwalk_more
    lea  rdi, [rip + b_dents]
    add  rdi, rbx
    movzx eax, byte ptr [rdi + 18]
    cmp  al, 8
    jne  .Lwalk_skip
    lea  rdi, [rdi + 19]
    cmp  byte ptr [rdi], '.'
    je   .Lwalk_skip
    mov  rsi, rdi
.Lwalk_len:
    cmp  byte ptr [rsi], 0
    je   .Lwalk_len_done
    inc  rsi
    jmp  .Lwalk_len
.Lwalk_len_done:
    mov  r8, rsi
    sub  r8, rdi
    cmp  r8, 3
    jb   .Lwalk_skip
    mov  cl, [rsi - 2]
    cmp  cl, [r14]
    jne  .Lwalk_skip
    mov  cl, [rsi - 1]
    cmp  cl, [r14 + 1]
    jne  .Lwalk_skip
    mov  [rip + g_namelen], r8
    lea  rsi, [rip + b_path]
    mov  rdx, [rip + g_dirname]
.Lwalk_pcopy:
    mov  cl, [rdx]
    test cl, cl
    jz   .Lwalk_pdone
    mov  [rsi], cl
    inc  rdx
    inc  rsi
    jmp  .Lwalk_pcopy
.Lwalk_pdone:
    mov  byte ptr [rsi], '/'
    inc  rsi
    lea  rdx, [rip + b_dents]
    add  rdx, rbx
    lea  rdx, [rdx + 19]
.Lwalk_pname:
    mov  cl, [rdx]
    mov  [rsi], cl
    inc  rdx
    inc  rsi
    test cl, cl
    jnz  .Lwalk_pname
    lea  rsi, [rip + b_stem]
    lea  rdx, [rip + b_dents]
    add  rdx, rbx
    lea  rdx, [rdx + 19]
    mov  r9, [rip + g_namelen]
    sub  r9, 2
    xor  r10, r10
.Lwalk_sname:
    cmp  r10, r9
    jae  .Lwalk_scut
    mov  al, [rdx]
    mov  [rsi], al
    inc  rdx
    inc  rsi
    inc  r10
    jmp  .Lwalk_sname
.Lwalk_scut:
    mov  byte ptr [rsi], 0
    lea  rdi, [rip + b_path]
    lea  rsi, [rip + b_stem]
    call r15
    test eax, eax
    jnz  .Lwalk_fail
.Lwalk_skip:
    lea  rdi, [rip + b_dents]
    add  rdi, rbx
    movzx eax, word ptr [rdi + 16]
    add  [rip + g_dpos], rax
    jmp  .Lwalk_ent
.Lwalk_end:
    mov  edi, [rip + g_dirfd]
    mov  eax, SYS_close
    syscall
    xor  eax, eax
    pop  r15
    pop  r14
    pop  rbx
    ret
.Lwalk_fail:
    mov  edi, [rip + g_dirfd]
    mov  eax, SYS_close
    syscall
    mov  eax, 1
    pop  r15
    pop  r14
    pop  rbx
    ret
.Lwalk_none:
    xor  eax, eax
    pop  r15
    pop  r14
    pop  rbx
    ret

.Lpkg:
    lea  rdi, [rip + s_frames]
    call .Lnonempty
    test eax, eax
    jz   .Lpkg_fetch
    lea  rdi, [rip + s_pcm]
    call .Lnonempty
    test eax, eax
    jnz  .Lpkg_need
.Lpkg_fetch:
    lea  rdi, [rip + s_cmd_fetch]
    call .Lself_cmd
    test eax, eax
    jnz  .Lpkg_fail
.Lpkg_need:
    lea  rdi, [rip + s_bin_x86]
    call .Lexists
    test eax, eax
    jz   .Lpkg_missing
    lea  rdi, [rip + s_bin_arm]
    call .Lexists
    test eax, eax
    jz   .Lpkg_missing
    lea  rdi, [rip + s_bin_win]
    call .Lexists
    test eax, eax
    jz   .Lpkg_missing
    lea  rdi, [rip + s_frames]
    call .Lexists
    test eax, eax
    jz   .Lpkg_missing
    lea  rdi, [rip + s_pcm]
    call .Lexists
    test eax, eax
    jz   .Lpkg_missing
    lea  rdi, [rip + s_build_frames60]
    call .Lexists
    test eax, eax
    jnz  .Lpkg_dirs
    lea  rdi, [rip + b_av0]
    lea  rsi, [rip + s_build_frames60]
    mov  [rip + b_av0], rsi
    mov  qword ptr [rip + b_av1], 0
    call .Lspawn
    test eax, eax
    jnz  .Lpkg_fail
.Lpkg_dirs:
    lea  rdi, [rip + s_dist]
    call .Lmkd
    lea  rdi, [rip + s_disttmp]
    call .Lmkd
    lea  rdi, [rip + s_dist]
    call .Lrmtree_kids
    lea  rdi, [rip + s_disttmp]
    call .Lrmtree
    lea  rdi, [rip + s_disttmp]
    call .Lmkd
    lea  rdi, [rip + s_d_linux]
    call .Lmkd
    lea  rdi, [rip + s_d_linux_data]
    call .Lmkd
    lea  rdi, [rip + s_d_linux_assets]
    call .Lmkd
    lea  rdi, [rip + s_bin_x86]
    lea  rsi, [rip + s_o_x86]
    call .Lcp
    test eax, eax
    jnz  .Lpkg_fail
    lea  rdi, [rip + s_frames]
    lea  rsi, [rip + s_o_frames]
    call .Lcp
    test eax, eax
    jnz  .Lpkg_fail
    lea  rdi, [rip + s_frames60]
    lea  rsi, [rip + s_o_frames60]
    call .Lcp
    test eax, eax
    jnz  .Lpkg_fail
    lea  rdi, [rip + s_pcm]
    lea  rsi, [rip + s_o_pcm]
    call .Lcp
    test eax, eax
    jnz  .Lpkg_fail
    lea  rdi, [rip + s_o_note_linux]
    lea  rsi, [rip + s_note_linux]
    call .Lwf
    test eax, eax
    jnz  .Lpkg_fail
    lea  rdi, [rip + s_tar_linux]
    lea  rsi, [rip + s_d_linux]
    call .Ltar_dir
    test eax, eax
    jnz  .Lpkg_fail
    lea  rdi, [rip + s_d_arm]
    call .Lmkd
    lea  rdi, [rip + s_d_arm_data]
    call .Lmkd
    lea  rdi, [rip + s_d_arm_assets]
    call .Lmkd
    lea  rdi, [rip + s_bin_arm]
    lea  rsi, [rip + s_o_arm]
    call .Lcp
    test eax, eax
    jnz  .Lpkg_fail
    lea  rdi, [rip + s_bin_arms]
    lea  rsi, [rip + s_o_arms]
    call .Lcp
    test eax, eax
    jnz  .Lpkg_fail
    lea  rdi, [rip + s_frames]
    lea  rsi, [rip + s_o_frames_a]
    call .Lcp
    test eax, eax
    jnz  .Lpkg_fail
    lea  rdi, [rip + s_frames60]
    lea  rsi, [rip + s_o_frames60_a]
    call .Lcp
    test eax, eax
    jnz  .Lpkg_fail
    lea  rdi, [rip + s_pcm]
    lea  rsi, [rip + s_o_pcm_a]
    call .Lcp
    test eax, eax
    jnz  .Lpkg_fail
    lea  rdi, [rip + s_o_note_arm]
    lea  rsi, [rip + s_note_arm]
    call .Lwf
    test eax, eax
    jnz  .Lpkg_fail
    lea  rdi, [rip + s_tar_arm]
    lea  rsi, [rip + s_d_arm]
    call .Ltar_dir
    test eax, eax
    jnz  .Lpkg_fail
    lea  rdi, [rip + s_d_win]
    call .Lmkd
    lea  rdi, [rip + s_d_win_data]
    call .Lmkd
    lea  rdi, [rip + s_d_win_assets]
    call .Lmkd
    lea  rdi, [rip + s_bin_win]
    lea  rsi, [rip + s_o_win]
    call .Lcp
    test eax, eax
    jnz  .Lpkg_fail
    lea  rdi, [rip + s_frames]
    lea  rsi, [rip + s_o_frames_w]
    call .Lcp
    test eax, eax
    jnz  .Lpkg_fail
    lea  rdi, [rip + s_frames60]
    lea  rsi, [rip + s_o_frames60_w]
    call .Lcp
    test eax, eax
    jnz  .Lpkg_fail
    lea  rdi, [rip + s_pcm]
    lea  rsi, [rip + s_o_pcm_w]
    call .Lcp
    test eax, eax
    jnz  .Lpkg_fail
    lea  rdi, [rip + s_o_note_win]
    lea  rsi, [rip + s_note_win]
    call .Lwf
    test eax, eax
    jnz  .Lpkg_fail
    lea  rdi, [rip + b_cwd]
    mov  esi, 4096
    mov  eax, 79
    syscall
    lea  rdi, [rip + b_zipabs]
    lea  rsi, [rip + b_cwd]
    call .Lstrcpy
    lea  rdi, [rip + b_zipabs]
    lea  rsi, [rip + s_slash2]
    call .Lstrcat
    lea  rdi, [rip + b_zipabs]
    lea  rsi, [rip + s_zip_out]
    call .Lstrcat
    lea  rsi, [rip + s_zip]
    mov  [rip + b_av0], rsi
    lea  rsi, [rip + s_zip_flags]
    mov  [rip + b_av1], rsi
    lea  rsi, [rip + b_zipabs]
    mov  [rip + b_av2], rsi
    lea  rsi, [rip + s_dot]
    mov  [rip + b_av3], rsi
    mov  qword ptr [rip + b_av4], 0
    lea  rdi, [rip + b_av0]
    lea  rsi, [rip + s_d_win]
    call .Lspawn_chdir
    test eax, eax
    jnz  .Lpkg_fail
    lea  rsi, [rip + s_ls]
    mov  [rip + b_av0], rsi
    lea  rsi, [rip + s_ls_flags]
    mov  [rip + b_av1], rsi
    lea  rsi, [rip + s_dist]
    mov  [rip + b_av2], rsi
    mov  qword ptr [rip + b_av3], 0
    lea  rdi, [rip + b_av0]
    call .Lspawn
    jmp  .Lp_ok
.Lpkg_missing:
    lea  rdi, [rip + s_need_msg]
    call .Lputs
.Lpkg_fail:
    mov  edi, 1
    mov  eax, SYS_exit
    syscall

.Ltar_dir:
    push rbx
    push r14
    mov  rbx, rdi
    mov  r14, rsi
    lea  rsi, [rip + s_tar2]
    mov  [rip + b_av0], rsi
    lea  rsi, [rip + s_tar_czf]
    mov  [rip + b_av1], rsi
    mov  [rip + b_av2], rbx
    lea  rsi, [rip + s_dash_C]
    mov  [rip + b_av3], rsi
    mov  [rip + b_av4], r14
    lea  rsi, [rip + s_dot]
    mov  [rip + b_av5], rsi
    mov  qword ptr [rip + b_av6], 0
    lea  rdi, [rip + b_av0]
    call .Lspawn
    pop  r14
    pop  rbx
    ret

.Lmkd:
    mov  esi, 0755
    mov  eax, SYS_mkdir
    syscall
    xor  eax, eax
    ret

.Lcp:
    push rbx
    push r14
    push r15
    mov  rbx, rdi
    mov  r14, rsi
    xor  esi, esi
    mov  eax, SYS_open
    syscall
    test eax, eax
    js   .Lcp_bad
    mov  r15d, eax
    mov  rdi, r14
    mov  esi, O_WRONLY + O_CREAT + O_TRUNC
    mov  edx, 0755
    mov  eax, SYS_open
    syscall
    test eax, eax
    js   .Lcp_close_bad
    mov  ebx, eax
.Lcp_loop:
    mov  edi, ebx
    mov  esi, r15d
    xor  edx, edx
    mov  r10d, 1048576
    mov  eax, 40
    syscall
    test eax, eax
    jg   .Lcp_loop
    mov  edi, r15d
    mov  eax, SYS_close
    syscall
    mov  edi, ebx
    mov  eax, SYS_close
    syscall
    xor  eax, eax
    pop  r15
    pop  r14
    pop  rbx
    ret
.Lcp_close_bad:
    mov  edi, r15d
    mov  eax, SYS_close
    syscall
.Lcp_bad:
    mov  eax, 1
    pop  r15
    pop  r14
    pop  rbx
    ret

.Lwf:
    push rbx
    push r14
    push r15
    mov  rbx, rdi
    mov  r14, rsi
    mov  rdi, r14
    call .Lstrlen
    mov  r15, rax
    mov  rdi, rbx
    mov  esi, O_WRONLY + O_CREAT + O_TRUNC
    mov  edx, 0644
    mov  eax, SYS_open
    syscall
    test eax, eax
    js   .Lwf_bad
    mov  ebx, eax
    mov  edi, ebx
    mov  rsi, r14
    mov  rdx, r15
    mov  eax, SYS_write
    syscall
    cmp  rax, r15
    jne  .Lwf_bad2
    mov  edi, ebx
    mov  eax, SYS_close
    syscall
    xor  eax, eax
    pop  r15
    pop  r14
    pop  rbx
    ret
.Lwf_bad2:
    mov  edi, ebx
    mov  eax, SYS_close
    syscall
.Lwf_bad:
    mov  eax, 1
    pop  r15
    pop  r14
    pop  rbx
    ret

.Lrmtree_kids:
    push rbx
    mov  rbx, rdi
    xor  esi, esi
    mov  eax, SYS_open
    syscall
    test eax, eax
    js   .Lrmk_done
    mov  r8d, eax
.Lrmk_loop:
    mov  edi, r8d
    lea  rsi, [rip + b_dents]
    mov  edx, 4096
    mov  eax, SYS_getdents64
    syscall
    test eax, eax
    jle  .Lrmk_close
    mov  [rip + g_dlen], eax
    mov  qword ptr [rip + g_dpos], 0
.Lrmk_ent:
    mov  r9, [rip + g_dpos]
    cmp  r9d, [rip + g_dlen]
    jae  .Lrmk_loop
    lea  rdi, [rip + b_dents]
    add  rdi, r9
    lea  rsi, [rdi + 19]
    cmp  byte ptr [rsi], '.'
    je   .Lrmk_skip
    mov  rdi, rbx
    call .Ljoin_rm
    mov  edi, eax
    mov  eax, 87
    syscall
.Lrmk_skip:
    mov  r9, [rip + g_dpos]
    lea  rdi, [rip + b_dents]
    add  rdi, r9
    movzx eax, word ptr [rdi + 16]
    add  [rip + g_dpos], rax
    jmp  .Lrmk_ent
.Lrmk_close:
    mov  edi, r8d
    mov  eax, SYS_close
    syscall
.Lrmk_done:
    pop  rbx
    ret

.Ljoin_rm:
    push rsi
    lea  rdi, [rip + b_tmpp]
    mov  rsi, rbx
    call .Lstrcpy
    lea  rdi, [rip + b_tmpp]
    mov  rsi, [rsp]
    call .Lstrcat
    pop  rsi
    lea  rax, [rip + b_tmpp]
    ret

.Lrmtree:
    push rbx
    mov  rbx, rdi
    lea  rdi, [rip + b_tmpp]
    mov  rsi, rbx
    call .Lstrcpy
    mov  rdi, rbx
    call .Lrmtree_kids
    mov  rdi, rbx
    mov  eax, 84
    syscall
    pop  rbx
    ret

.Lself_cmd:
    push rbx
    mov  rbx, rdi
    lea  rdi, [rip + b_selfpath]
    mov  esi, 4096
    mov  eax, 89
    syscall
    test eax, eax
    jle  .Lself_bad
    lea  rdx, [rip + b_selfpath]
    mov  byte ptr [rdx + rax], 0
    lea  rdi, [rip + b_selfav]
    lea  rax, [rip + b_selfpath]
    mov  [rip + b_selfav], rax
    mov  [rip + b_selfav + 8], rbx
    mov  qword ptr [rip + b_selfav + 16], 0
    lea  rdi, [rip + b_selfav]
    call .Lspawn
    pop  rbx
    ret
.Lself_bad:
    mov  eax, 1
    pop  rbx
    ret

.Lspawn_chdir:
    push rbx
    push r14
    mov  rbx, rdi
    mov  r14, rsi
    mov  eax, SYS_fork
    syscall
    test eax, eax
    js   .Lsc_bad
    jnz  .Lsc_parent
    mov  rdi, r14
    mov  eax, 80
    syscall
    mov  rdi, rbx
    call .Lexecvp
    mov  edi, 127
    mov  eax, SYS_exit
    syscall
.Lsc_parent:
    mov  r12d, eax
.Lsc_wait:
    lea  rsi, [rip + g_status]
    mov  edi, r12d
    xor  edx, edx
    xor  r10d, r10d
    mov  eax, SYS_wait4
    syscall
    cmp  eax, r12d
    jne  .Lsc_wait
    mov  eax, [rip + g_status]
    test eax, eax
    jnz  .Lsc_bad
    xor  eax, eax
    pop  r14
    pop  rbx
    ret
.Lsc_bad:
    mov  eax, 1
    pop  r14
    pop  rbx
    ret

.Lfa:
    lea  rdi, [rip + s_frames]
    call .Lnonempty
    test eax, eax
    jz   .Lfa_download
    lea  rdi, [rip + s_frames60]
    call .Lnonempty
    test eax, eax
    jz   .Lfa_download
    lea  rdi, [rip + s_pcm]
    call .Lnonempty
    test eax, eax
    jz   .Lfa_download
    lea  rdi, [rip + s_assets_ok]
    call .Lputs
    jmp  .Lp_ok
.Lfa_download:
    lea  rdi, [rip + s_dl_msg]
    call .Lputs
    lea  rsi, [rip + s_curl]
    mov  [rip + b_av0], rsi
    lea  rsi, [rip + s_curl_flags]
    mov  [rip + b_av1], rsi
    lea  rsi, [rip + s_retry]
    mov  [rip + b_av2], rsi
    lea  rsi, [rip + s_retry_n]
    mov  [rip + b_av3], rsi
    lea  rsi, [rip + s_dash_o]
    mov  [rip + b_av4], rsi
    lea  rsi, [rip + s_tmp_tar]
    mov  [rip + b_av5], rsi
    lea  rsi, [rip + s_url]
    mov  [rip + b_av6], rsi
    mov  qword ptr [rip + b_av7], 0
    lea  rdi, [rip + b_av0]
    call .Lspawn
    test eax, eax
    jz   .Lfa_hash
    lea  rdi, [rip + s_dl_fail]
    call .Lputs
    mov  edi, 1
    mov  eax, SYS_exit
    syscall
.Lfa_hash:
    lea  rsi, [rip + s_sha256sum]
    mov  [rip + b_av0], rsi
    lea  rsi, [rip + s_tmp_tar]
    mov  [rip + b_av1], rsi
    mov  qword ptr [rip + b_av2], 0
    lea  rdi, [rip + b_av0]
    lea  rsi, [rip + s_sha_out]
    call .Lspawn_redir
    lea  rdi, [rip + s_sha_out]
    call .Lcheck_sha
    test eax, eax
    jz   .Lfa_bad_sha
    lea  rsi, [rip + s_tar2]
    mov  [rip + b_av0], rsi
    lea  rsi, [rip + s_tar_xzf]
    mov  [rip + b_av1], rsi
    lea  rsi, [rip + s_tmp_tar]
    mov  [rip + b_av2], rsi
    lea  rsi, [rip + s_dash_C]
    mov  [rip + b_av3], rsi
    lea  rsi, [rip + s_dot]
    mov  [rip + b_av4], rsi
    mov  qword ptr [rip + b_av5], 0
    lea  rdi, [rip + b_av0]
    call .Lspawn
    test eax, eax
    jnz  .Lfa_fail
    lea  rdi, [rip + s_assets_done]
    call .Lputs
    jmp  .Lp_ok
.Lfa_bad_sha:
    lea  rdi, [rip + s_sha_bad]
    call .Lputs
.Lfa_fail:
    mov  edi, 1
    mov  eax, SYS_exit
    syscall

.Lcheck_sha:
    push rbx
    mov  rdi, rdi
    xor  esi, esi
    mov  eax, SYS_open
    syscall
    test eax, eax
    js   .Lcheck_no
    mov  ebx, eax
    mov  edi, ebx
    lea  rsi, [rip + b_sha]
    mov  edx, 64
    mov  eax, SYS_read
    syscall
    mov  edi, ebx
    mov  [rip + g_shalen], eax
    mov  eax, SYS_close
    syscall
    cmp  dword ptr [rip + g_shalen], 64
    jl   .Lcheck_no
    lea  rdi, [rip + b_sha]
    lea  rsi, [rip + s_sha_want]
    mov  ecx, 64
.Lcheck_loop:
    mov  al, [rdi]
    mov  dl, [rsi]
    cmp  al, dl
    jne  .Lcheck_no
    inc  rdi
    inc  rsi
    dec  ecx
    jnz  .Lcheck_loop
    mov  eax, 1
    pop  rbx
    ret
.Lcheck_no:
    xor  eax, eax
    pop  rbx
    ret

.Lspawn_redir:
    push rbx
    push r14
    mov  rbx, rdi
    mov  r14, rsi
    mov  eax, SYS_fork
    syscall
    test eax, eax
    js   .Lsr_bad
    jnz  .Lsr_parent
    mov  rdi, r14
    mov  esi, O_WRONLY + O_CREAT + O_TRUNC
    mov  edx, 0644
    mov  eax, SYS_open
    syscall
    test eax, eax
    js   .Lsr_child_fail
    mov  edi, eax
    mov  esi, 1
    mov  eax, 33
    syscall
    mov  eax, SYS_close
    syscall
    mov  rdi, rbx
    call .Lexecvp
.Lsr_child_fail:
    mov  edi, 127
    mov  eax, SYS_exit
    syscall
.Lsr_parent:
    mov  r12d, eax
.Lsr_wait:
    lea  rsi, [rip + g_status]
    mov  edi, r12d
    xor  edx, edx
    xor  r10d, r10d
    mov  eax, SYS_wait4
    syscall
    cmp  eax, r12d
    jne  .Lsr_wait
    mov  eax, [rip + g_status]
    test eax, eax
    jnz  .Lsr_bad
    xor  eax, eax
    pop  r14
    pop  rbx
    ret
.Lsr_bad:
    mov  eax, 1
    pop  r14
    pop  rbx
    ret

.Lnonempty:
    push rbx
    mov  rbx, rdi
    lea  rsi, [rip + b_stat]
    mov  eax, 4
    syscall
    test eax, eax
    jnz  .Lnonempty_no
    lea  rax, [rip + b_stat]
    mov  rax, [rax + 48]
    test rax, rax
    jz   .Lnonempty_no
    mov  eax, 1
    pop  rbx
    ret
.Lnonempty_no:
    xor  eax, eax
    pop  rbx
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


s_cmd_tools:   .asciz "build_tools"
s_cmd_fetch:   .asciz "fetch_assets"
s_all:         .asciz "all"
s_sfx:         .asciz ".S"
s_dir_tools:   .asciz "asm/tools"
s_dir_a64_src: .asciz "asm/tools/aarch64"
s_dir_win_src: .asciz "asm/tools/win64"
s_dir_a64_out: .asciz "build/tools/aarch64/"
s_dir_win_out: .asciz "build/tools/win64/"
s_build_slash: .asciz "build/"
s_build_tools: .asciz "build/tools"
s_dir_a64:     .asciz "build/tools/aarch64"
s_dir_win:     .asciz "build/tools/win64"
s_dot_o:       .asciz ".o"
s_dot_exe:     .asciz ".exe"
s_dash_s2:     .asciz "-s"
s_static:      .asciz "-static"
s_dash_I:      .asciz "-I"
s_cc_tail21:   .asciz "/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android21-clang"
s_env_cc:      .asciz "AARCH64_CC"
s_env_ndkh:    .asciz "ANDROID_NDK_HOME"
s_no_cc:       .asciz "没有 aarch64 交叉编译器（设 ANDROID_NDK_HOME 或 AARCH64_CC）"
s_bt_usage:    .asciz "用法: batool build_tools [linux|android|windows|all]"
s_frames:      .asciz "data/frames.bin"
s_frames60:    .asciz "data/frames60.bin"
s_pcm:         .asciz "assets/audio.pcm"
s_assets_ok:   .asciz "素材已就位"
s_tmp_tar:     .asciz "/tmp/badapple-assets.tar.gz"


s_curl:        .asciz "curl"
s_curl_flags:  .asciz "-fsSL"
s_retry:       .asciz "--retry"
s_retry_n:     .asciz "2"
s_url:         .asciz "https://github.com/Caesar1486/badapple-terminal-player/releases/download/assets/badapple-assets.tar.gz"
s_dl_msg:      .asciz "下载 https://github.com/Caesar1486/badapple-terminal-player/releases/download/assets/badapple-assets.tar.gz"
s_dl_fail:     .asciz "下载失败，换成浏览器打开上面的地址再手动解压到仓库根目录"
s_sha256sum:   .asciz "sha256sum"
s_sha_out:     .asciz "/tmp/badapple-assets.sha"
s_sha_want:    .ascii "5815ff5e1c4e9b77127bb0b49c6ddc14d6de885e7b0fdf9dcb05045cdd5d940c"
s_sha_bad:     .asciz "校验不符"
s_tar2:        .asciz "tar"
s_tar_xzf:     .asciz "-xzf"
s_dash_C:      .asciz "-C"
s_dot:         .asciz "."
s_slash2:      .asciz "/"
s_assets_done: .asciz "素材就位：data/frames.bin data/frames60.bin assets/audio.pcm"


s_cmd_pkg:     .asciz "package"
s_dist:        .asciz "build/dist"
s_disttmp:     .asciz "build/dist_tmp"
s_bin_x86:     .asciz "build/badapple_asm"
s_bin_arm:     .asciz "build/badapple_arm64"
s_bin_arms:    .asciz "build/badapple_arm64_static"
s_bin_win:     .asciz "build/badapple.exe"
s_build_frames60: .asciz "build/frames60"
s_need_msg:    .asciz "缺少构建产物或素材，先跑 batool linux / android / windows，再跑 batool package"
s_ls:          .asciz "ls"
s_ls_flags:    .asciz "-lh"
s_zip:         .asciz "zip"
s_zip_flags:   .asciz "-qr"
s_zip_out:     .asciz "build/dist/badapple-windows-x64.zip"
s_tar3:        .asciz "tar"
s_tar_czf:     .asciz "czf"
s_tar_linux:   .asciz "build/dist/badapple-linux-x86_64.tar.gz"
s_tar_arm:     .asciz "build/dist/badapple-android-arm64.tar.gz"
s_d_linux:     .asciz "build/dist_tmp/linux"
s_d_arm:       .asciz "build/dist_tmp/android"
s_d_win:       .asciz "build/dist_tmp/windows"
s_d_linux_data: .asciz "build/dist_tmp/linux/data"
s_d_linux_assets: .asciz "build/dist_tmp/linux/assets"
s_d_arm_data:  .asciz "build/dist_tmp/android/data"
s_d_arm_assets: .asciz "build/dist_tmp/android/assets"
s_d_win_data:  .asciz "build/dist_tmp/windows/data"
s_d_win_assets: .asciz "build/dist_tmp/windows/assets"
s_o_x86:       .asciz "build/dist_tmp/linux/badapple_asm"
s_o_arm:       .asciz "build/dist_tmp/android/badapple_arm64"
s_o_arms:      .asciz "build/dist_tmp/android/badapple_arm64_static"
s_o_win:       .asciz "build/dist_tmp/windows/badapple.exe"
s_o_frames:    .asciz "build/dist_tmp/linux/data/frames.bin"
s_o_frames60:  .asciz "build/dist_tmp/linux/data/frames60.bin"
s_o_pcm:       .asciz "build/dist_tmp/linux/assets/audio.pcm"
s_o_frames_a:  .asciz "build/dist_tmp/android/data/frames.bin"
s_o_frames60_a: .asciz "build/dist_tmp/android/data/frames60.bin"
s_o_pcm_a:     .asciz "build/dist_tmp/android/assets/audio.pcm"
s_o_frames_w:  .asciz "build/dist_tmp/windows/data/frames.bin"
s_o_frames60_w: .asciz "build/dist_tmp/windows/data/frames60.bin"
s_o_pcm_w:     .asciz "build/dist_tmp/windows/assets/audio.pcm"
s_o_note_linux: .asciz "build/dist_tmp/linux/说明.txt"
s_o_note_arm:  .asciz "build/dist_tmp/android/说明.txt"
s_o_note_win:  .asciz "build/dist_tmp/windows/说明.txt"


s_note_linux:
    .ascii "Bad Apple!! 终端播放器 · Linux x86_64\n\n"
    .ascii "直接运行使用 30 fps：\n  ./badapple_asm\n"
    .ascii "要 60 fps：\n  ./badapple_asm --fps 60\n"
    .ascii "两档均为完整 3 分 39 秒，均带音轨。\n\n"
    .ascii "包内 data/frames.bin 是 30 帧用，data/frames60.bin 是 60 帧用，assets/audio.pcm 是整首歌。\n"
    .ascii "常用参数：\n  --fps 60            直接播 60 帧\n  --start 3000        从第 3000 帧开始\n"
    .ascii "  --limit 300         只放 300 帧\n  --plain             只出字符，不出颜色\n"
    .ascii "  --no-audio          静音\n  --device null       换 ALSA 设备\n"
    .ascii "  --file 别的.bin     换帧文件\n  --help              参数一览\n\n"
    .ascii "环境：64 位 Linux、glibc 2.17+、libasound2；终端至少 80 列，UTF-8。\n\0"
s_note_linux_len = . - s_note_linux

s_note_arm:
    .ascii "Bad Apple!! 终端播放器 · 安卓 arm64（Termux）\n\n"
    .ascii "  chmod +x badapple_arm64\n  ./badapple_arm64\n"
    .ascii "↑/↓ 选中后回车开始；也可按 1 播 30 帧、2 播 60 帧、3 退出。\n"
    .ascii "画面按 80×30 从原片逐帧采样，30/60 两档用同一份数据。\n"
    .ascii "画面用边缘星点勾轮廓、内部细纹抖动填充，窄终端自动 2×2 采样。\n"
    .ascii "启动按终端尺寸排版：宽取满列，高按 4:3 视觉比例算，屏幕够高就铺满，\n"
    .ascii "画面下方一条进度线。终端行列变化（软键盘弹起、收起、旋转）会重算重绘。\n"
    .ascii "不想看菜单：\n  ./badapple_arm64 --fps 60\n"
    .ascii "两档均为完整 3 分 39 秒，均带音轨。\n\n"
    .ascii "包内 data/frames.bin 是 30 帧用，data/frames60.bin 是 60 帧用，assets/audio.pcm 是整首歌。\n"
    .ascii "需要 Android 8 以上。老系统没有 AAudio 时，用同目录的 badapple_arm64_static，只有画面。\n\n"
    .ascii "常用参数：--fps / --start / --limit / --plain / --file / --help。音轨固定读 assets/audio.pcm。\n\0"
s_note_arm_len = . - s_note_arm

s_note_win:
    .ascii "\357\273\277"
    .ascii "Bad Apple!! 终端播放器 · Windows 10/11 x64\n\n"
    .ascii "双击 badapple.exe，出现菜单：\n  1) 30 fps   2) 60 fps   3) quit\n"
    .ascii "按 1 开始，3 分 39 秒，带音轨。\n\n"
    .ascii "启动时会把控制台设成 80×32 并切到 UTF-8，30 行画面不滚动。\n"
    .ascii "窗口仍不对：右键标题栏 → 属性 → 布局，改成 80 列 × 32 行；Alt+Enter 全屏。\n\n"
    .ascii "拷贝时带上 data\\ 与 assets\\ 两个目录，只拷 exe 会报“打不开帧数据文件”。\n"
    .ascii "首次运行若提示“Windows 已保护你的电脑”，点“更多信息”→“仍要运行”。\n\n"
    .ascii "跳过菜单（设环境变量，注意引号，cmd 会把等号后的空格算进值）：\n"
    .ascii "  set \"BADAPPLE_FPS=60\" && badapple.exe\n"
    .ascii "  BADAPPLE_START 起始帧   BADAPPLE_LIMIT 帧数   BADAPPLE_PLAIN=1 只出字符\n"
    .ascii "  BADAPPLE_FILE 换帧文件   BADAPPLE_PCM 换音轨\n\n"
    .ascii "环境：Windows 10 1809+ / 11 x64。\0"
s_note_win_len = . - s_note_win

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

g_dirfd:   .skip 4
g_dlen:    .skip 4
g_dpos:    .skip 8
g_dirname: .skip 8
b_path:    .skip 512
b_stem:    .skip 512
b_obj:     .skip 512
b_bin:     .skip 512
b_ccpath:  .skip 512
b_av0: .skip 8
b_av1: .skip 8
b_av2: .skip 8
b_av3: .skip 8
b_av4: .skip 8
b_av5: .skip 8
b_av6: .skip 8
b_av7: .skip 8
b_av8: .skip 8
b_av9: .skip 8
b_av10: .skip 8
b_av11: .skip 8
b_stat:    .skip 144

g_namelen: .skip 8
g_argc:    .skip 8
g_shalen:  .skip 4
b_sha:     .skip 128

b_selfpath: .skip 4096
b_selfav:   .skip 32
b_tmpp:     .skip 512
b_cwd:      .skip 4096
b_zipabs:   .skip 4096
