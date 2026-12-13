assume cs:code, ds:data, ss:stack           ; 三个段分别对应三个段寄存器

data segment                                ; 数据段
	dw 0123h, 0456h, 0789h, 0abch, 0defh, 0fedh, 0cbah, 0987h ; 8 个字的数据
data ends                                   ; 数据段结束

stack segment                               ; 栈段
	dw 0,0,0,0,0,0,0,0                  ; 8 个字 = 16 字节栈空间
stack ends                                  ; 栈段结束

code segment                                ; 代码段开始

start:                                      ; 入口标号
	mov ax,stack                        ; 取栈段段地址
	mov ss,ax                           ; ss 指向栈段
	mov sp,16                           ; sp 指向栈段末端（16 字节）
	
	mov ax,data                         ; 取数据段段地址
	mov ds,ax                           ; ds 指向数据段
	
	push ds:[0]                         ; 把第 1 个字压栈
	push ds:[2]                         ; 把第 2 个字压栈
	pop ds:[2]                          ; 先弹出的写回第 2 个字
	pop ds:[0]                          ; 再弹出的写回第 1 个字，两个字因此互换
	
	mov ax,4c00h                        ; 准备退出程序
	int 21h                             ; 返回 DOS
	
code ends                                   ; 代码段结束

end start                                   ; 汇编结束并指定入口为 start
