assume cs:code                              ; cs 与代码段 code 对应
code segment                                ; 代码段开始
    mov ax,2000h                            ; 准备用 2000H 段（注意：本行之后 ds 并未真正赋值，实验里需在 Debug 中手动设置）
    mov al,[0]                              ; 读 ds:0000 的一个字节到 al
    mov bl,[1]                              ; 读 ds:0001 的一个字节到 bl
    mov cl,[2]                              ; 读 ds:0002 的一个字节到 cl
    mov dl,[3]                              ; 读 ds:0003 的一个字节到 dl

    mov ax,4c00h                            ; 准备退出程序
    int 21h                                 ; 返回 DOS
code ends                                   ; 代码段结束
end                                         ; 汇编结束，未指定入口
