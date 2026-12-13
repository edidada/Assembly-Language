assume cs:code                              ; 声明 cs 与代码段 code 对应

data segment                                ; 数据段：既作字符串缓冲区，又被 divdw/dtoc 借用
    db 10 dup (0)                           ; 10 字节缓冲区，用来存放转换后的十进制字符串
data ends                                   ; 数据段结束

code segment                                ; 代码段开始
start:                                      ; 入口标号
    mov ax,12666                            ; 待转换的数值
    mov bx,data                             ; 数据段段地址
    mov ds,bx                               ; ds 定位 data 段
    mov si,0                                ; si = 缓冲区偏移
    call dtoc                               ; 把 ax 转成以 0 结尾的十进制字符串写入 ds:si
    mov dh,8                                ; 显示行号 8
    mov dl,3                                ; 显示列号 3
    mov cl,2                                ; 颜色 02H（黑底绿字）
    call show_str                           ; 显示刚转换好的字符串
    mov ax,4c00h                            ; 准备退出程序
    int 21h                                 ; 返回 DOS

dtoc:                                       ; 入口：ax = 待转换数，ds:si = 目标缓冲区；出口：缓冲区里是以 0 结尾的字符串
    push ax                                 ; 保护现场
    push bx                                 ; 保护 bx
    push si                                 ; 保护 si
    mov bx,10                               ; 除数 10
    mov di,0                                ; di 记录数字个数
dtoc_core:                                  ; 反复除以 10，余数压栈
    mov cx,ax                               ; 用 cx 判断 ax 是否已经除到 0
    jcxz dtoc_out                           ; ax = 0 说明所有位都取完了
    mov dx,0                                ; 余数求出来后要归零，否则影响下一次 div 的高位
    div bx                                  ; ax = 商，dx = 余数（0~9）
    add dx,30H                              ; 数字转 ASCII
    push dx                                 ; 压栈暂存；最后压入的是最高位
    inc di                                  ; 数字个数加 1
    jmp short dtoc_core                     ; 继续取下一位
dtoc_out:                                   ; 数字已全部压栈
    mov cx,di                               ; 循环次数 = 数字个数
    mov si,0                                ; 从缓冲区首字节开始写
s:                                          ; 弹栈写回，顺序正好是高位在前
    pop [si]                                ; 弹出一个字符，写入 ds:si
    inc si                                  ; 指向下一个字节（后写的高字节 0 会被覆盖）
    loop s                                  ; 直到所有位写完
    pop si                                  ; 恢复现场
    pop bx                                  ; 恢复 bx
    pop ax                                  ; 恢复 ax
    ret                                     ; 返回调用者

show_str:                                   ; 在 dh 行、dl 列、用 cl 颜色显示 ds:si 处以 0 结尾的字符串
    push si                                 ; 保护现场
    push ax                                 ; 保护 ax
    push cx                                 ; 子程序要用到 cl，所以要保存 cx
    push bx                                 ; 保护 bx
show_addr:                                  ; 计算显存中的起始偏移
    mov ax,0B800H                           ; 显存段地址
    mov es,ax                               ; es 关联显存区
    mov bx,0                                ; 偏移地址 bx 初始化为 0
    mov al,00A0H                            ; 行偏移：每行 160 字节，用 8 位乘法就够了
    mul dh                                  ; ax = 00A0H × dh
    add bx,ax                               ; 累加行偏移（8 位乘法的结果就在 ax 里，无需处理 ah）
    mov al,0002H                            ; 列偏移：每列 2 字节
    mul dl                                  ; ax = 0002H × dl
    add bx,ax                               ; 累加列偏移
    mov al,cl                               ; 把颜色属性暂存到 al，后面 cl 要用来取字符
show_core:                                  ; 逐字符写入显存
    mov cl,[si]                             ; 先取字符，判断是否以 0 结束
    mov ch,0                                ; cx = 字符值
    jcxz ok                                 ; 是 0 就结束
    mov es:[bx],cl                          ; 字符写入显存偶数字节
    mov es:[bx+1],al                        ; 属性写入奇数字节
    inc si                                  ; 数据区下一个字符
    add bx,2                                ; 显存前进 2 字节（字符 + 属性）
    jmp short show_core                     ; 继续下一个字符
ok:                                         ; 字符串结束
    pop bx                                  ; 按相反顺序恢复
    pop cx                                  ; 恢复 cx
    pop ax                                  ; 恢复 ax
    pop si                                  ; 恢复 si
    ret                                     ; 返回调用者

code ends                                   ; 代码段结束
end start                                   ; 指定入口为 start
