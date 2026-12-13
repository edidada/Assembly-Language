assume cs:code                              ; 声明 cs 与代码段 code 对应
code segment                                ; 代码段开始
start:                                      ; 入口标号
    mov ax,0b800h                           ; 显存段地址
    mov es,ax                               ; es 指向显存
    mov di,160*12                           ; 起始位置：第 12 行行首
    mov bx,offset s-offset se               ; 负位移：se 到 s 的距离取反，供例程改写返回地址
    mov cx,80                               ; 循环 80 次，正好写满一行
s:                                          ; 循环体入口，也是例程返回时要跳回的位置
    mov byte ptr es:[di],'!'                ; 在当前列写一个 '!'（属性字节未动，沿用显存原值）
    add di,2                                ; 前进一列
    int 7ch                                 ; 调用例程：cx 减 1，不为 0 就回到 s
se:                                         ; 循环结束后的落点
    nop                                     ; 占位；例程返回后由此继续
    mov ax,4c00h                            ; 准备退出程序
    int 21h                                 ; 返回 DOS
code ends                                   ; 代码段结束
end start                                   ; 指定入口为 start
