assume cs:code                              ; cs 与代码段 code 对应
code segment                                ; 代码段开始

    mov ax,0                                ; ds 段设为 0
    mov ds,ax                               ; ds 指向中断向量表所在段
    mov ds:[26h],ax                         ; 把 int 9 入口地址的段值部分（0:0026H 处的字）清零

    mov ax,4c00h                            ; 准备退出程序
    int 21h                                 ; 返回 DOS

code ends                                   ; 代码段结束
end                                         ; 汇编结束
