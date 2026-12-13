assume cs:code,ds:data                      ; cs、ds 分别对应代码段和数据段
data segment                                ; 数据段
    db 'unIX'                               ; 4 个字节，大小写混合
    db 'foRK'                               ; 又 4 个字节
data ends                                   ; 数据段结束
code segment                                ; 代码段开始
start:                                      ; 入口标号
    mov al,'a'                              ; al = 61H
    mov bl,'b'                              ; bl = 62H

    mov ax,4c00h                            ; 准备退出程序
    int 21h                                 ; 返回 DOS
code ends                                   ; 代码段结束
end start                                   ; 汇编结束并指定入口为 start
