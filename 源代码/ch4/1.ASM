assume cs:codesg                            ; 声明 cs 与代码段 codesg 对应，段内标号和变量都相对它定位

codesg segment                              ; 代码段开始，偏移从 0 算起
    mov ax,0123h                            ; ax = 0123H
    mov bx,0456h                            ; bx = 0456H
    add ax,bx                               ; ax = 0123H + 0456H = 0579H
    add ax,ax                               ; ax = ax + ax = 0AF2H，等价于把 ax 左移一位

    mov ax,4c00h                            ; ah = 4CH 是 DOS 的"带返回码结束程序"功能号，al = 00H 是返回码
    int 21h                                 ; 调用 DOS 中断，程序正常退出

codesg ends                                 ; 代码段结束
end                                         ; 汇编结束；没写 start，Debug 载入后从 cs:ip 当前值执行第一条指令
