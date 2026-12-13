assume cs:codesg,ds:datasg,ss:stacksg       ; 三个段分别对应三个段寄存器

datasg segment                              ; 数据段：4 行文字
    db 'ibm             '                   ; 第 1 行：ibm
    db 'dec             '                   ; 第 2 行：dec
    db 'dos             '                   ; 第 3 行：dos
    db 'vax             '                   ; 第 4 行：vax
datasg ends                                 ; 数据段结束

stacksg segment				;定义一个段，用来做栈段，容量为16个字节
	dw 0,0,0,0,0,0,0,0                  ; 8 个字 = 16 字节
stacksg ends                                ; 栈段结束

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
	push cx			;将外层循环的cx值压栈
	mov si,0                            ; si 是行内偏移
	mov cx,3		;cx设置为内层循环的次数
S:                                          ; 内层循环入口
	mov al,[bx+si]                      ; 取一个字母
	and al,11011111b                    ; bit5 清零，转大写
	mov [bx+si],al                      ; 写回
	inc si                              ; 行内偏移加 1
	loop s                              ; 内层循环 3 次
	
	add bx,16                           ; 指向下一行
	pop cx			;从栈顶弹出原cx的值，恢复cx
	loop s0			;外层循环的loop指令将cx中的计数值减1

	mov ax, 4c00H                       ; 准备退出程序
	int 21H                             ; 返回 DOS
	
codesg ends                                 ; 代码段结束
end start                                   ; 汇编结束并指定入口为 start
