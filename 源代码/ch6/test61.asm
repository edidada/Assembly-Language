assume cs:codesg                            ; cs 与代码段 codesg 对应

codesg segment                              ; 代码段开始
	dw 0123h,0456h,0789h,0abch,0defh,0fedh,0cbah,0987h ; 代码段里的 8 个字数据
start: 	mov ax,0                            ; 入口：ds 设为 0000H
		mov ds,ax                   ; ds 指向 0000H
		mov bx,0                    ; 偏移从 0 开始

		mov cx,8                    ; 共 8 个字
S:		mov ax,[bx]                 ; 读 0000:bx 处的字
		mov cs:[bx],ax              ; 写到代码段同一偏移处
		add bx,2                    ; 指向下一个字
		loop s                      ; 8 个字搬完

		mov ax,4c00h                ; 准备退出程序
		int 21h                     ; 返回 DOS

codesg ends                                 ; 代码段结束

end start                                   ; 汇编结束并指定入口为 start
