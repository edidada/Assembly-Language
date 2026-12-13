assume cs:code                              ; 声明 cs 与代码段 code 对应
code segment                                ; 代码段开始
    s1: db 'Good,better,best,','$'          ; 第 1 条要显示的文字，'$' 是 int 21h/9 的结束符
    s2: db 'Never let it rest,','$'         ; 第 2 条
    s3: db 'Till good is better,','$'       ; 第 3 条
    s4: db 'And better,best.','$'           ; 第 4 条
    s:  dw offset s1,offset s2,offset s3,offset s4 ; 四条字符串的偏移，构成直接定址表
    row: db 2,4,6,8                         ; 四条文字各自要显示的行号
start:                                      ; 入口标号
    mov ax,cs                               ; 本程序里数据就在代码段内
    mov ds,ax                               ; ds 指向代码段，s 和 row 才能被访问
    mov bx,offset s                         ; bx 指向偏移表的首项
    mov si,offset row                       ; si 指向行号表的首项
    mov cx,4                                ; 共 4 条文字
ok:                                         ; 循环体入口
    mov bh,0                                ; 显示页号 0
    mov dh,[si]                             ; dh = 本条文字的行号
    mov dl,0                                ; dl = 0，从行首开始
    mov ah,2                                ; int 10h 功能 2：设置光标位置
    int 10h                                 ; 光标定位到 dh 行、dl 列
    mov dx,[bx]                             ; dx = 本条字符串的偏移（表里存的是 dw）
    mov ah,9                                ; int 21h 功能 9：显示以 '$' 结尾的字符串
    int 21h                                 ; 输出字符串
    add bx,2                                ; 指向表中下一项
    inc si                                  ; 指向下一个行号
    loop ok                                 ; 4 条都显示完就结束
    mov ax,4c00h                            ; 准备退出程序
    int 21h                                 ; 返回 DOS
code ends                                   ; 代码段结束
end start                                   ; 指定入口为 start
