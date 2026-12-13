assume cs:code                              ; 声明 cs 与代码段 code 对应
code segment                                ; 代码段开始
start:                                      ; 入口标号
    mov ax,0                                ; 中断向量表在 0000H 段
    mov es,ax                               ; es 指向向量表
    mov word ptr es:[7ch*4],200h            ; 把 7CH 号中断的入口偏移改为 200H
    mov word ptr es:[7ch*4+2],0             ; 入口段地址改为 0
    mov ax,cs                               ; 源：本程序的代码段
    mov ds,ax                               ; ds 指向代码段
    mov si,offset lp                        ; 源偏移：lp 处
    mov ax,0                                ; 目的段：0
    mov es,ax                               ; es 指向 0000H
    mov di,200h                             ; 目的偏移：200H
    mov cx,offset lpend - offset lp         ; 例程字节数
    cld                                     ; 正向复制
    rep movsb                               ; 搬到 0000:0200
    mov ax,4c00h                            ; 安装完就退出，由调用者程序 int 7ch 使用
    int 21h                                 ; 返回 DOS
lp:                                         ; 例程本体：按 dh 行、dl 列、cl 颜色显示 ds:si 处的 0 结尾字符串
    push ax                                 ; 保护用到的寄存器
    push es                                 ; 保护 es
    push di                                 ; 保护 di
    mov ax,0b800h                           ; 显存段地址
    mov es,ax                               ; es 指向显存
    mov di,0                                ; di 用于累加显存偏移
    mov ah,0                                ; 8 位乘法要求 ah = 0
    mov al,160                              ; 每行 160 字节
    mul dh                                  ; ax = 160 × 行号
    add di,ax                               ; 累加行偏移
    mov al,2                                ; 每列 2 字节
    mul dl                                  ; ax = 2 × 列号
    add di,ax                               ; 累加列偏移
show_str:                                   ; 逐字符写入显存
    cmp byte ptr [si],0                     ; 判断是否到字符串结尾
    je ok                                   ; 是 0 就结束
    mov al,[si]                             ; 取字符
    mov es:[di],al                          ; 字符写入偶数字节
    mov es:[di+1],cl                        ; 属性直接用调用者给的 cl
    inc si                                  ; 下一个字符（注意：本实现没有保护 si）
    add di,2                                ; 显存前进一列
    jmp short show_str                      ; 继续
ok:                                         ; 显示结束
    pop di                                  ; 按相反顺序恢复
    pop es                                  ; 恢复 es
    pop ax                                  ; 恢复 ax
    iret                                    ; 弹出 ip、cs、flags，返回调用者
lpend:                                      ; 例程结尾标记
    nop                                     ; 占位，仅用于计算例程长度
code ends                                   ; 代码段结束
end start                                   ; 指定入口为 start
