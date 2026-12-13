assume cs:code                              ; cs 与代码段 code 对应

code segment                                ; 代码段开始
start:                                      ; 入口标号
	mov ah,3                            ; 功能号 3：向上滚动一行
	int 7ch                             ; 调用 7CH 号中断例程
	
	mov ax,4c00h                        ; 准备退出程序
	int 21h                             ; 返回 DOS
	
code ends                                   ; 代码段结束
end start                                   ; 汇编结束并指定入口为 start
