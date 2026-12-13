assume cs:code                              ; cs 与代码段 code 对应
code segment                                ; 代码段开始
    mov ax,0ffffh                           ; 源段：FFFFH
    mov ds,ax                               ; ds 指向 FFFFH 段
    mov bx,6	;以上，设置ds:bx指向ffff:6
    
    mov al,[bx]                             ; 读 FFFF:6 的一个字节到 al
    mov ah,0	;以上，设置(al)=((ds*16)+(bx),(ah)=0
    
    mov dx,0	;累加寄存器清0
    
    mov cx,3	;循环3次 
 s: add dx,ax                               ; 循环体：把 ax 累加到 dx
    loop s		;以上累加计算（ax）*3
	
	mov ax,4c00h                        ; 准备退出程序
	int 21h		;程序返回

code ends                                   ; 代码段结束
end                                         ; 汇编结束
