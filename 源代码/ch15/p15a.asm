assume cs:code                              ; cs 与代码段 code 对应

stack segment                               ; 栈段
	db 128 dup(0)                       ; 128 字节栈空间
stack ends                                  ; 栈段结束

data segment                                ; 数据段：存放旧 int9 的入口
	dw 0,0                              ; 两个字：偏移、段地址
data ends                                   ; 数据段结束

code segment                                ; 代码段开始
start:                                      ; 入口标号
	mov ax,stack                        ; 取栈段段地址
	mov ss,ax                           ; ss 指向栈段
	mov sp,128                          ; sp 指向栈顶
	
	mov ax,data                         ; 取数据段段地址
	mov ds,ax                           ; ds 指向数据段
	
	mov ax,0                            ; 中断向量表所在段
	mov es,ax                           ; es 指向 0000H

	push es:[9*4]                       ; 取旧 int9 入口偏移
	pop ds:[0]                          ; 存到 ds:0
	push es:[9*4+2]                     ; 取旧 int9 入口段地址
	pop ds:[2] 							;将原来的int 9中断例程的入口地址保存到ds:0 ds:2单元中

	cli                                 ; 关中断
	mov word ptr es:[9*4],offset int9   ; 新入口偏移：本例程的 int9
	mov es:[9*4+2],cs 					;在中断向量表中设置新的int 9中断例程的入口地址
	sti                                 ; 开中断

	mov ax,0b800h                       ; 显存段地址
	mov es,ax                           ; es 指向显存
	mov ah,'a'                          ; 要显示的字符从 a 开始
s:                                          ; 循环体入口
	mov es:[160*12+40*2],ah             ; 第 12 行第 40 列写一个字符
	call delay                          ; 调用延时，让字符变化看得见
	inc ah                              ; 下一个字符
	cmp ah,'z'                          ; 到 z 为止
	jna s                               ; 不超过 z 就继续

	mov ax,0                            ; 中断向量表所在段
	mov es,ax                           ; es 重新指向 0000H
	
	cli                                 ; 关中断，恢复旧向量
	push ds:[0]                         ; 取保存的偏移
	pop es:[9*4]                        ; 写回向量表
	push ds:[2]                         ; 取保存的段地址
	pop es:[9*4+2]		;将中断向量表中 int 9 中断例程的入口恢复为原来的地址
	sti                                 ; 开中断

	mov ax,4C00h                        ; 准备退出程序
	int 21h                             ; 返回 DOS

delay:                                      ; 延时子程序
	push ax                             ; 保护 ax
	push dx                             ; 保护 dx
	mov dx,10h                          ; 外层计数初值
	mov ax,0                            ; 内层计数初值
s1:                                         ; 内层循环
	sub ax,1                            ; ax 减 1
	sbb dx,0                            ; 向 dx 借位
	cmp ax,0                            ; ax 减到 0 了吗
	jne s1                              ; 没到 0 继续
	cmp dx,0                            ; dx 也减到 0 了吗
	jne s1                              ; 没到 0 继续
	pop dx                              ; 恢复 dx
	pop ax                              ; 恢复 ax
	ret                                 ; 返回调用者

;------以下为新的int 9中断例程--------------
int9:                                       ; 新的 int9 例程（直接装在代码段里）
	push ax                             ; 保护 ax
	push bx                             ; 保护 bx
	push es                             ; 保护 es
	
	in al,60h                           ; 读键盘扫描码

	pushf                               ; 复制一份 flags
	pushf                               ; 再压一份，供下面弹出
	pop bx                              ; 弹出到 bx
	and bh,1111100b                     ; 按书中的掩码修改标志副本
	push bx                             ; 压回修改后的标志
	popf                                ; 弹到 flags，制造"中断发生时"的环境
	call dword ptr ds:[0] 	;对int指令进行模拟，调用原来的int 9中断例程
	
	cmp al,1                            ; ESC 的扫描码是 01H
	jne int9ret                         ; 不是 ESC 就直接返回
	
	mov ax,0B800h                       ; 显存段地址
	mov es,ax                           ; es 指向显存
	inc byte ptr es:[160*12+40*2+1] ;将属性值加1，改变颜色
int9ret:                                    ; 返回路径
	pop es                              ; 恢复 es
	pop bx                              ; 恢复 bx
	pop ax                              ; 恢复 ax
	iret                                ; 中断返回

code ends                                   ; 代码段结束
end start                                   ; 汇编结束并指定入口为 start
