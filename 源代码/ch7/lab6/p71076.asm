assume cs:codesg,ds:datasg                  ; cs、ds 分别对应代码段和数据段

datasg segment                              ; 数据段：6 行菜单
    db '1. file         '                   ; 第 1 行，每行固定 16 字节
    db '2. edit         '                   ; 第 2 行
    db '3. search       '                   ; 第 3 行
    db '4. view         '                   ; 第 4 行
    db '5. options      '                   ; 第 5 行
    db '6. help         '                   ; 第 6 行
datasg ends                                 ; 数据段结束

codesg segment                              ; 代码段开始
start:                                      ; 入口标号
	mov ax,datasg                       ; 取数据段段地址
    mov ds,ax                               ; ds 指向数据段
    mov bx,0                                ; bx 是行偏移，每行 16 字节
    
    mov cx,6                                ; 共 6 行
s:                                          ; 循环体入口
    mov al,[bx+3]		;定位R行，第3列字母传入al中
    and al,11011111b	;第R行，第3列字母改成大写
    mov [bx+3],al		;传回结果
    add bx,16			;下一行
    loop s                                  ; 6 行都改完
    
    mov ax,4c00h                            ; 准备退出程序
    int 21h                                 ; 返回 DOS
    
codesg ends                                 ; 代码段结束

end start                                   ; 汇编结束并指定入口为 start
