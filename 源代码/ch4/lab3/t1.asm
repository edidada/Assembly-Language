assume cs:codesg                            ; 只声明 cs，本例用段寄存器直接给 ss 赋值，不靠 assume

codesg segment                              ; 代码段开始

    mov ax,2000H                            ; 准备把栈段设到 2000H 段
    mov ss,ax                               ; ss = 2000H，栈段确定
    mov sp,0                                ; sp = 0，栈顶指向段首；此时再 push 会让 sp 回绕到 FFFEH
    add sp,10                               ; sp = 000AH，相当于跳过 5 个字，为下面的 pop 准备位置
    pop ax                                  ; 读 2000:000A 处的字给 ax（该处内容不确定），sp 变为 000CH
    pop bx                                  ; 读 2000:000C 处的字给 bx，sp 变为 000EH
    push ax                                 ; sp 先减到 000CH，再把 ax 写到 2000:000C
    push bx                                 ; sp 减到 000AH，把 bx 写到 2000:000A
    pop ax                                  ; 此时栈顶是刚压入的 bx 值，ax 与 bx 的值互换
    pop bx                                  ; 取出原先 ax 的值，两个寄存器各自换到了对方的值

    mov ax,4c00H                            ; 准备退出程序
    int 21H                                 ; 返回 DOS

codesg ends                                 ; 代码段结束

end                                         ; 未指定入口，在 Debug 里用 t 单步观察 sp 变化
