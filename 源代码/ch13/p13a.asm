assume cs:code                              ; 声明 cs 与代码段 code 对应
data segment                                ; 数据段
    db "conversation",0                     ; 要显示的字符串，以 0 结尾
data ends                                   ; 数据段结束

code segment                                ; 代码段开始
start:                                      ; 入口标号
    mov ax,0                                ; 中断向量表在 0000H 段
    mov es,ax                               ; es 指向向量表
    mov word ptr es:[7ch*4],200h            ; 把 7CH 号中断的入口偏移改成 200H
    mov word ptr es:[7ch*4+2],0             ; 入口段地址改成 0，即新例程位于 0000:0200
    mov ax,cs                               ; 源：本例程所在的代码段
    mov ds,ax                               ; ds 指向代码段，准备复制
    mov si,offset lp                        ; 源偏移：lp 处
    mov ax,0                                ; 目的段：0
    mov es,ax                               ; es 指向 0000H 段
    mov di,200h                             ; 目的偏移：200H
    mov cx,offset lpend - offset lp         ; 要复制的字节数
    cld                                     ; 正向复制，si、di 递增
    rep movsb                               ; 把例程搬到 0000:0200
    mov ax,data                             ; 数据段段地址
    mov ds,ax                               ; ds 重新指向数据段
    mov si,0                                ; si = 字符串内偏移
    mov ax,0b800h                           ; 显存段地址
    mov es,ax                               ; es 指向显存
    mov di,160*12+34*2                      ; 起始位置：第 12 行、第 34 列（160 字节/行、2 字节/列）
    mov bx,offset s - offset ok             ; 负数位移：ok 与 s 之间的字节距离，取反后备用
s:                                          ; 循环体入口，也是例程返回时要跳回的位置
    cmp byte ptr [si],0                     ; 遇到字符串结尾的 0 就退出
    je ok                                   ; 相等则跳出循环
    mov al,[si]                             ; 取一个字符
    mov es:[di],al                          ; 写入显存偶数字节
    mov dl,10001111b                        ; 属性 8FH：闪烁、黑底、白字
    mov es:[di+1],dl                        ; 写入显存奇数字节
    inc si                                  ; 下一个字符
    add di,2                                ; 显存前进一列
    int 7ch                                 ; 调用自装的例程；它修改返回地址，iret 后回到 s
ok:                                         ; 显示完毕
    mov ax,4c00h                            ; 准备退出程序
    int 21h                                 ; 返回 DOS
lp:                                         ; 中断例程本体，会被复制到 0000:0200
    push bp                                 ; 保护 bp
    mov bp,sp                               ; bp = 当前 sp，此时 [bp+2] 正是 iret 要弹出的 ip
    add [bp+2],bx                           ; 直接改写栈里的返回地址，加上一个负位移
    pop bp                                  ; 恢复 bp
    iret                                    ; 弹出 ip、cs、flags；ip 已被改到 s，于是形成循环
lpend:                                      ; 例程结尾标记，只用于计算长度
    nop                                     ; 占位，仅用于计算例程长度
code ends                                   ; 代码段结束
end start                                   ; 指定入口为 start
