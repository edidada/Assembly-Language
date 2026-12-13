; 本书源码使用 MASM 5.x，允许把 "addr" 当作标号；
; JWasm/MASM 6+ 默认把它视为保留字，这里恢复为普通标识符。
; @Version 只有 MASM 6+/JWasm 才定义，MASM 5.x 会跳过这条指令。
ifdef @Version                              ; 仅当汇编器定义了 @Version（MASM 6+ / JWasm）时进入
option nokeyword:<addr>                     ; 取消 addr 的保留字身份，使下面的 addr: 标号合法
endif                                       ; 条件汇编结束

assume cs:code                              ; 声明 cs 与代码段 code 对应
data segment                                ; 数据段
    db 'Welcome to masm!',0                 ; 以 0 结尾的字符串，子程序靠 0 判断结束
data ends                                   ; 数据段结束

stack segment stack                         ; stack 参数表示这是栈段，链接时据此设置 ss:sp
    db 16 dup (0)                           ; 16 字节栈空间，只够本程序使用
stack ends                                  ; 栈段结束

code segment                                ; 代码段开始
start:                                      ; 入口标号
    mov dh,8                                ; dh = 行号 8
    mov dl,3                                ; dl = 列号 3
    mov cl,2                                ; cl = 颜色属性 02H（黑底绿字）
    mov ax,data                             ; 数据段段地址
    mov ds,ax                               ; ds 指向数据段，供 [si] 取字符
    mov si,0                                ; si = 字符串内偏移
    call show_str                           ; 调用显示子程序
    mov ax,4c00h                            ; 准备退出程序
    int 21h                                 ; 返回 DOS
show_str:                                   ; 在 dh 行、dl 列、用 cl 颜色显示 ds:si 处的字符串
    push si                                 ; 保护调用者用到的 si
    push ax                                 ; 保护 ax
    push cx                                 ; 子程序要用 cl 做循环计数，先保存
addr:                                       ; 原本是 MASM 5.x 里合法的标号名 addr
    mov ax,0B800H                           ; 显存段地址
    mov es,ax                               ; es 指向显存
    mov bx,0                                ; bx 用于累加显存偏移
    mov cl,dh                               ; 行数作为循环次数
    mov ch,0                                ; cx = dh
sdh:                                        ; 按行累加偏移
    add bx,00A0H                            ; 每行 160 字节 = 00A0H
    loop sdh                                ; 循环 dh 次，得到行偏移
    mov cl,dl                               ; 列数作为循环次数
    mov ch,0                                ; cx = dl
sdl:                                        ; 按列累加偏移
    add bx,0002H                            ; 每列 2 字节
    loop sdl                                ; 循环 dl 次，得到列偏移
show:                                       ; 逐字符写入显存
    mov cl,[si]                             ; 取当前字符
    mov ch,0                                ; cx = 字符值，用来判断是否为 0
    jcxz ok                                 ; 是 0 就结束
    mov al,[si]                             ; al 暂存字符
    mov es:[bx],al                          ; 字符写入偶数字节
    pop ax                                  ; 弹出的正是最后压入的 cx，低字节就是颜色值
    mov es:[bx+1],al                        ; 颜色写入奇数字节
    push ax                                 ; 再压回，保持栈平衡
    inc si                                  ; 指向下一个字符
    add bx,2                                ; 显存前进一列
    jmp short show                          ; 继续下一个字符
ok:                                         ; 字符串结束
    pop cx                                  ; 按相反顺序恢复
    pop ax                                  ; 恢复 ax
    pop si                                  ; 恢复 si
    ret                                     ; 返回调用者

code ends                                   ; 代码段结束
end start                                   ; 指定入口为 start
