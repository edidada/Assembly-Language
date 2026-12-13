assume cs:codesg, ss:stacksg, ds:datasg     ; 三个段分别对应三个段寄存器

stacksg segment                             ; 栈段
	dw 0,0,0,0,0,0,0,0                  ; 8 个字 = 16 字节
stacksg ends                                ; 栈段结束

datasg segment                              ; 数据段：4 行，每行 16 字节
    db '1. display      '                   ; 第 1 行，名字从第 4 个字节开始
    db '2. brows        '                   ; 第 2 行：brows
    db '3. replace      '                   ; 第 3 行：replace
    db '4. modify       '                   ; 第 4 行：modify
datasg ends                                 ; 数据段结束

codesg segment                              ; 代码段开始
start:                                      ; 入口标号
	mov ax,stacksg                      ; 取栈段段地址
	mov ss,ax                           ; ss 指向栈段
	mov sp,16                           ; sp 指向栈段末端
	mov ax,datasg                       ; 取数据段段地址
	mov ds,ax                           ; ds 指向数据段
	mov bx,0                            ; bx 是行偏移
	
	mov cx,4                            ; 外层 4 行
s0:                                         ; 外层循环入口
	push cx			;外层循环的cx值压栈
	mov si,0                            ; si 是行内偏移
	mov cx,4		;cx设置为内层循环的次数
s:                                          ; 内层循环入口
	mov al,[bx+3+si]	;定位bx行3+si列
	and al,11011111b	;大小写转换
	mov [bx+3+si],al	;修改后的数据写回内存
	inc si                              ; 行内偏移加 1
	loop s                              ; 内层循环 4 次
	
	add bx,16                           ; 指向下一行
	pop cx			;从栈顶弹出原cx的值，恢复cx
	loop s0			;外层循环的loop指令将cx中的计数值减1
	
	mov ax,4c00h                        ; 准备退出程序
	int 21h                             ; 返回 DOS
codesg ends                                 ; 代码段结束

end start                                   ; 汇编结束并指定入口为 start
