assume cs:code                              ; cs 与代码段 code 对应

a segment                                   ; a 段：16 个字
	dw 1,2,3,4,5,6,7,8,9,0ah,0bh,0ch,0dh,0eh,0fh,0ffh ; 16 个递增后突变的字，便于观察逆序
a ends                                      ; a 段结束

b segment                                   ; b 段：8 个字，拿来当栈
	dw 0,0,0,0,0,0,0,0                  ; 8 个字 = 16 字节
b ends                                      ; b 段结束

code segment                                ; 代码段开始
start:                                      ; 入口标号
	mov ax,a                            ; 取 a 段段地址
	mov ds,ax		;ds指向a段
	mov ax,b                            ; 取 b 段段地址
	mov ss,ax		;ss指向b段
	mov sp,16		;栈中有8个字，栈空间16字节
	
	mov bx,0                            ; 偏移从 0 开始
	mov cx,8                            ; 共 8 个字
s:                                          ; 循环体入口
	push [bx]                           ; 把 a 段的字压栈：sp 递减，b 段从高端往下被填满
	add bx,2		;偏移地址移动一个字
	loop s                              ; 压完 8 个字
	
	mov ax,4c00h                        ; 准备退出程序
	int 21h                             ; 返回 DOS

code ends                                   ; 代码段结束

end start                                   ; 汇编结束并指定入口为 start
