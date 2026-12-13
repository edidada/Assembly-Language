assume cs:code                              ; cs 与代码段 code 对应

code segment                                ; 代码段开始
start:                                      ; 入口标号
	mov ah,2                            ; 功能号 2：设置背景色
	mov al,3                            ; 颜色值 3
	int 7ch                             ; 调用 7CH 号中断例程
	
	mov ax,4c00h                        ; 准备退出程序
	int 21h                             ; 返回 DOS
	
code ends                                   ; 代码段结束
end start                                   ; 汇编结束并指定入口为 start
