assume cs:code                              ; 声明 cs 与代码段 code 对应
code segment                                ; 代码段开始
start:                                      ; 入口标号
    mov ax,4240H                            ; 被除数的低 16 位 L = 4240H
    mov dx,000FH                            ; 被除数的高 16 位 H = 000FH，所以被除数 = 0F4240H = 1000000
    mov cx,0AH                              ; 除数 N = 10
    call divdw                              ; 调用防溢出除法：1000000 / 10
    mov ax,4c00h                            ; 准备退出程序
    int 21h                                 ; 返回 DOS；结果在 ax 商、dx 商高位、cx 余数，可在 Debug 里看
divdw:                                      ; 入口：ax = L，dx = H，cx = N；出口：ax/dx = 商，cx = 余数
    push ax                                 ; 保存 L 到栈顶
    push dx                                 ; 保存 H
    push cx                                 ; 保存 N，此后栈顶依次是 cx、dx、ax
divdw_core:                                 ; 核心：先算 H/N，再算 (rem(H/N)·65536 + L)/N
    mov bp,sp                               ; bp 指向栈顶，用 [bp] 这类固定偏移访问刚才保存的值
    mov ax,[bp+2]                           ; 取保存的 H（dx 槽）
    mov dx,0                                ; 高位清零：现在算的是 H/N，不是 X/N
    div word ptr [bp]                       ; 除数是 [bp] 里的 N；ax = H/N 的商，dx = 余数
    mov [bp+2],ax                           ; 商写回 dx 槽，作为结果的高 16 位
    mov ax,[bp+4]                           ; 取保存的 L（ax 槽）；此时 dx 里是 rem(H/N)，正好是下一步的高 16 位
    div word ptr [bp]                       ; (rem(H/N):L) / N；ax = 结果低 16 位，dx = 最终余数
    mov [bp+4],ax                           ; 商写回 ax 槽
    mov [bp],dx                             ; 余数写回 cx 槽
divdw_out:                                  ; 按相反顺序恢复寄存器
    pop cx                                  ; cx = 余数
    pop dx                                  ; dx = 商的高 16 位
    pop ax                                  ; ax = 商的低 16 位
    ret                                     ; 返回调用者

code ends                                   ; 代码段结束
end start                                   ; 指定入口为 start
