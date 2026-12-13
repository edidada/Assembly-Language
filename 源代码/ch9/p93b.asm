assume cs:codesg                            ; 声明 cs 与代码段 codesg 对应
codesg segment                              ; 代码段开始
start:                                      ; 入口标号，由 end start 指定
    mov ax,0                                ; ax 清零，用来验证 add 有没有执行
    mov bx,0                                ; bx 清零，本例未再使用
    jmp short s                             ; 8 位位移的短跳转，跳过下一条指令
    add ax,1                                ; 被跳过：若执行，ax 会变成 1
s:                                          ; 跳转目标
    inc ax                                  ; ax = 1，说明 add ax,1 确实没有执行
codesg ends                                 ; 代码段结束
end start                                   ; 汇编结束并指定入口为 start
