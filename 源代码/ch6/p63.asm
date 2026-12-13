; 本书源码使用 MASM 5.x，允许把 "c" 当作段名；
; JWasm/MASM 6+ 默认把它视为保留字，这里恢复为普通标识符。
; @Version 只有 MASM 6+/JWasm 才定义，MASM 5.x 会跳过这条指令。
ifdef @Version                              ; 仅当汇编器定义了 @Version（MASM 6+/JWasm）时进入
option nokeyword:<c>                        ; 取消 c 的保留字身份，使下面 c segment 合法
endif                                       ; 条件汇编结束

assume cs:b, ds:a, ss:c                     ; 声明代码段、数据段、栈段各自对应的段寄存器

a segment                                   ; a 段：数据源
	dw 0123h, 0456h, 0789h, 0abch, 0defh, 0fedh, 0cbah, 0987h ; 8 个字 = 16 字节
a ends                                      ; a 段结束

c segment                                   ; c 段：拿来当栈空间
	dw 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0  ; 16 个字 = 32 字节栈空间
c ends                                      ; c 段结束

b segment                                   ; b 段：代码段
d:                                          ; 入口标号
	mov ax,c                            ; 取 c 段的段地址
	mov ss,ax                           ; ss 指向 c 段
	mov sp,20h		;希望用c段当作栈空间，设置ss:sp指向c：20
	
	mov ax,a                            ; 取 a 段的段地址
	mov ds,ax		;希望用ds：bx访问a段中的数据，ds指向a段
	
	mov bx, 0		;ds：bx指向a段中的第一个单元mov cx,8
s:                                          ; 入栈循环入口
	push [bx]                           ; 把 a 段的一个字压栈
	add bx,2                            ; 指向下一个字
	loop s			;以上将a段中的0～15单元中的8个字型数据依次入栈
	
	mov bx,0                            ; 偏移重新从 0 开始
	mov cx,8                            ; 共 8 个字
s0:                                         ; 出栈循环入口
	pop [bx]                            ; 弹出一个字写回 a 段，后进先出，于是数据被倒序
	add bx,2                            ; 指向下一个字
	loop s0			;以上依次出栈8个字型数据到a段的0～15单元中
	
	mov ax,4c00h                        ; 准备退出程序
	int 21h                             ; 返回 DOS
	
b ends                                      ; b 段结束

end d			;d处是要执行的第一条指令，即程序的入口
