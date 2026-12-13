assume cs:code                              ; 声明 cs 与代码段 code 对应
data segment                                ; 数据段
    db "welcome to masm!",0                 ; 要显示的字符串
data ends                                   ; 数据段结束
code segment                                ; 代码段开始
start:                                      ; 入口标号
    mov dh,10                               ; 行号 10
    mov dl,10                               ; 列号 10
    mov cl,2                                ; 颜色 02H（黑底绿字）
    mov ax,data                             ; 数据段段地址
    mov ds,ax                               ; ds 指向数据段
    mov si,0                                ; si = 字符串内偏移
    int 7ch                                 ; 调用已安装的 7CH 号例程显示字符串
    mov ax,4c00h                            ; 准备退出程序
    int 21h                                 ; 返回 DOS
code ends                                   ; 代码段结束
end start                                   ; 指定入口为 start
