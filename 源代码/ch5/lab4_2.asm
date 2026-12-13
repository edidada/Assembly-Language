assume cs:code                              ; cs 与代码段 code 对应
code segment                                ; 代码段开始
	mov ax,0020h                        ; 目标段：0020H
	mov ds,ax		;通过ax中介修改段地址寄存器ds
	mov bx,0		;偏移地址记录
	mov cx,64		;循环次数计数
	
s:  mov ds:[bx],bx	;传送数据
	inc bx                              ; 偏移加 1
	loop s                              ; 重复 64 次，填满 0020:0~003FH
	
	mov ax,4c00h                        ; 准备退出程序
	int 21h                             ; 返回 DOS
code ends                                   ; 代码段结束
end                                         ; 汇编结束
