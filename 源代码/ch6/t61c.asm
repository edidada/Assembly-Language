assume cs:codesg, ss:stack, ds:datasg       ; 三个段分别对应三个段寄存器
datasg segment                              ; 数据段
	dw 1122h,3344h,5566h,7788h,99aah,0bbcch,0ddeeh,0ff00h ; 8 个字的源数据
datasg ends                                 ; 数据段结束

stack segment                               ; 栈段
	dw 0,0,0,0,0,0                      ; 6 个字 = 12 字节栈空间
stack ends                                  ; 栈段结束

codesg segment                              ; 代码段
	dw 0123h, 0456h,0789h,0abch,0defh,0fedh, 0cbah, 0987h ; 代码段里另有一份数据

start:                                      ; 入口标号
	mov ax,stack                        ; 取栈段段地址
	mov ss,ax                           ; ss 指向栈段
	mov sp,02h                          ; sp 设为 0002H：与 12 字节的空间不匹配，push 会回绕，仅作观察
	
	mov ax,datasg                       ; 取数据段段地址
	mov ds,ax                           ; ds 指向数据段
	mov bx,0                            ; 偏移从 0 开始
	mov cx,8                            ; 共 8 个字
s:                                          ; 循环体入口
	push ds:[bx]                        ; 把 datasg 段的一个字压栈
	pop cs:[bx]                         ; 弹出写到代码段同一偏移处
	add bx,2                            ; 指向下一个字
	loop s                              ; 8 个字搬完
	
	mov ax,4c00h                        ; 准备退出程序
	int 21h                             ; 返回 DOS
	
codesg ends                                 ; 代码段结束

end start                                   ; 汇编结束并指定入口为 start
