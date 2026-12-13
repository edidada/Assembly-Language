; =====================================================================
; CI smoke test for the GitHub Actions build matrix.
;
; This is a tiny, self-contained 16-bit DOS (MASM small-model) program
; that proves the whole toolchain works end-to-end on a runner:
;
;   1. JWasm assembles this file into a runnable DOS .EXE (jwasm -mz)
;   2. DOSBox runs the .EXE
;   3. The program writes a marker file (C:\CI_OK.TXT) and exits
;   4. The CI checks the marker file exists -> "compile AND run" passed
;
; It does not depend on any video/keyboard hardware, so it runs
; headlessly under DOSBox with SDL_VIDEODRIVER=dummy on every OS.
; =====================================================================

assume cs:code, ds:data, ss:stack           ; cs、ds、ss 分别对应代码段、数据段、栈段

data segment                                ; 数据段
    fname   db  'CI_OK.TXT', 0          ; ASCIZ file name written to C:
    msg     db  'ASSEMBLY_CI_RUN_OK', 13, 10 ; 要写进文件的标记字符串，后跟回车换行
    mlen    equ $ - msg                 ; length of the message bytes
data ends                                   ; 数据段结束

stack segment stack                         ; 栈段；stack 参数让链接器据此设置 ss:sp
    db 256 dup (?)                      ; default stack for the .EXE
stack ends                                  ; 栈段结束

code segment                                ; 代码段开始
start:                                      ; 入口标号
    ; --- set DS to our data segment ---
    mov ax, data                            ; 取数据段段地址
    mov ds, ax                              ; ds 指向数据段

    ; --- INT 21h / 3Ch : create file "CI_OK.TXT" ---
    mov ah, 3ch                             ; DOS 功能 3CH：创建文件
    mov cx, 0                           ; normal attribute
    lea dx, fname                           ; dx 指向文件名
    int 21h                                 ; 创建 CI_OK.TXT，返回的句柄在 ax
    mov bx, ax                          ; save file handle

    ; --- INT 21h / 40h : write the marker string ---
    mov ah, 40h                             ; DOS 功能 40H：写文件
    mov cx, mlen                            ; 写 mlen 个字节
    lea dx, msg                             ; dx 指向字符串
    int 21h                                 ; 写入标记字符串

    ; --- INT 21h / 3Eh : close the file ---
    mov ah, 3eh                             ; DOS 功能 3EH：关闭文件
    int 21h                                 ; 关闭句柄 bx

    ; --- INT 21h / 4Ch : terminate with return code 0 ---
    mov ax, 4c00h                           ; DOS 功能 4CH：带返回码退出
    int 21h                                 ; 返回码 0 表示成功
code ends                                   ; 代码段结束

end start                                   ; 汇编结束并指定入口为 start
