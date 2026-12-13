assume cs:code                              ; cs 与代码段 code 对应
code segment                                ; 代码段开始
    mov ax,cs                               ; 源段：本程序代码段
    mov ds,ax                               ; ds 指向代码段
    mov ax,0020h                            ; 目的段：0020H
    mov es, ax                              ; es 指向目的段
    mov bx,0                                ; 偏移从 0 开始
    mov cx,23                               ; 复制本程序开头的 23 字节
s:  mov al,[bx]                             ; 从代码段取一个字节
    mov es:[bx],al                          ; 写到 0020:bx
    inc bx                                  ; 偏移加 1
    loop s                                  ; 复制完 23 字节
    mov ax,4c00h                            ; 准备退出程序
    int 21h                                 ; 返回 DOS
code ends                                   ; 代码段结束
end                                         ; 汇编结束
