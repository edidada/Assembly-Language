assume cs:code                              ; 声明 cs 与代码段 code 对应
code segment                                ; 代码段开始
start:                                      ; 入口标号
    mov ax,2000H                            ; 数据放在 2000H 段
    mov ds,ax                               ; ds 指向数据段，[bx] 默认从 ds 取段地址
    mov bx,0                                ; bx 作为数据区偏移，从 0 开始
s:                                          ; 循环体入口
    mov cl,[bx]                             ; 取一个字节到 cl
    mov ch,0                                ; ch 清零，使 cx 等于该字节的数值（0~255）
    add cl,1                                ; 该字节加 1
    inc bx                                  ; 指向下一个字节
    loop s                                  ; cx = 当前字节值 + 1，减 1 后不为 0 就回到 s，循环次数由数据内容决定
ok:                                         ; 循环结束
    dec bx                                  ; 循环跳出前 bx 多加了一次，减回指向最后被处理的字节
    mov dx,bx                               ; 把偏移存进 dx，便于 Debug 里用 r 命令查看
    mov ax,4c00h                            ; 准备退出程序
    int 21h                                 ; 返回 DOS
code ends                                   ; 代码段结束
end start                                   ; 指定入口为 start
