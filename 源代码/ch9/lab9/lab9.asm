assume cs:codesg                            ; 声明 cs 与代码段 codesg 对应
data segment                                ; 数据段
    db "welcome to masm!"                   ; 要显示的 16 个字符，后面没有结束符，靠 cx = 16 控制长度
    db 3 dup (02H,24H,71H)                  ; 三行各自的属性字节：02H 黑底绿字、24H 绿底红字、71H 白底蓝字
data ends                                   ; 数据段结束

codesg segment                              ; 代码段开始
start:                                      ; 入口标号
    mov ax,data                             ; 数据段段地址送入 ax
    mov ds,ax                               ; ds 定位数据区
    mov bx,0B800H                           ; 显存段地址
    mov es,bx                               ; es 定位显存区
    mov bx,067EH                            ; 起始位置：0640H（10 行 × 160 字节）+ 003EH（31 列 × 2 字节）
    mov si,0                                ; si 是字符串内的字节偏移
    mov cx,16                               ; "welcome to masm!" 共 16 个字符，循环 16 次
s:                                          ; 循环体入口
    mov al,[si]                             ; 取一个字符，字符只占显存偶数字节
    mov es:[bx],al                          ; 写入第 1 行同一列；三行字符相同，所以一次取、三次写
    mov es:[bx+00A0H],al                    ; 下一行同列：行距 160 字节 = 00A0H
    mov es:[bx+0140H],al                    ; 再下一行
    mov ah,02h                              ; 第 1 行属性：黑底绿字（0000 0010B）
    mov es:[bx+1],ah                        ; 属性写在字符后面的奇数字节；三行颜色不同，只能分开写
    mov ah,24h                              ; 第 2 行属性：绿底红字（0010 0100B）
    mov es:[bx+00A1H],ah                    ; 下一行同列属性位
    mov ah,71h                              ; 第 3 行属性：白底蓝字（0111 0001B）
    mov es:[bx+0141H],ah                    ; 再下一行同列属性位
    inc si                                  ; 数据区前进 1 字节，取下一个字符
    add bx,2                                ; 显存前进 2 字节（字符 + 属性），即下一列
    loop s                                  ; cx 减 1，不为 0 就继续
    mov ax,4c00h                            ; 准备退出程序
    int 21h                                 ; 返回 DOS
codesg ends                                 ; 代码段结束
end start                                   ; 指定入口为 start
