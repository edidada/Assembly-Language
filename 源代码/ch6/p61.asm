assume cs: code                             ; cs 与代码段 code 对应

code segment                                ; 代码段开始

    dw 0123h,0456h,0789h,0abch,0defh,0fedh,0cbah,0987h ; 8 个字的数据，和指令放在同一个段里
    mov bx,0                                ; 偏移从 0 开始
    mov ax,0                                ; 累加器清零

    mov cx,8                                ; 共 8 个字
    s: add ax, cs:[bx]                      ; 把代码段里的数据累加到 ax（段前缀 cs 不能省）
    add bx,2                                ; 指向下一个字

    loop s                                  ; 累加完 8 个字

    mov ax, 4c00h                           ; 准备退出程序
    int 21h                                 ; 返回 DOS

code ends                                   ; 代码段结束

end                                         ; 汇编结束
