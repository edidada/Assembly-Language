assume cs:codesg                            ; 声明 cs 与代码段 codesg 对应
codesg segment                              ; 代码段开始
start:                                      ; 入口标号
    mov ax,0                                ; ax 清零
    mov bx,0                                ; bx 清零，本例未再使用
    jmp far ptr s                           ; 段间跳转，机器码为 EA + 偏移 + 段，共 5 字节，与 8 位位移无关
    db 256 dup (0)                          ; 填 256 个 0，把 s 推远，说明段间跳转不受 ±128 的限制
s:                                          ; 跳转目标
    add ax,1                                ; ax = 1
    inc ax                                  ; ax = 2
codesg ends                                 ; 代码段结束
end start                                   ; 指定入口为 start
