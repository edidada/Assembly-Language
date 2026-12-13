assume cs:code                              ; cs 与代码段 code 对应

stack segment                               ; 栈段：中断例程运行时使用
	db 128 dup (0)                      ; 128 字节栈空间
stack ends                                  ; 栈段结束

code segment                                ; 代码段开始
start:                                      ; 入口标号
	mov ax,stack                        ; 取栈段段地址
	mov ss,ax                           ; ss 指向栈段
	mov sp,128                          ; sp 指向栈顶（128 字节）
	
	push cs                             ; 把 cs 压栈
	pop ds                              ; 再弹出到 ds，省掉一条 mov ds,ax

	mov ax,0                            ; 目的段：0000H
	mov es,ax                           ; es 指向 0000H

	mov si,offset int9 					;设置ds:si指向源地址
	mov di,204h      					;设置es:di指向目的地址
	mov cx,offset int9end-offset int9 	;设置cx为传输长度
	cld              					;设置传输方向为正
	rep movsb                           ; 把新的 int9 复制到 0000:0204

	push es:[9*4]                       ; 把旧 int9 入口的偏移压栈
	pop es:[200h]                       ; 存到 0000:0200，留给新例程转发
	push es:[9*4+2]                     ; 把旧 int9 入口的段地址压栈
	pop es:[202h]                       ; 存到 0000:0202

	cli                                 ; 关中断，改向量表期间不被键盘中断打断
	mov word ptr es:[9*4],204h          ; 新 int9 入口偏移设为 204H
	mov word ptr es:[9*4+2],0           ; 新 int9 入口段地址设为 0
	sti                                 ; 开中断

	mov ax,4000h                        ; 结束程序（ah=40H，常规写法是 4C00H）
	int 21h                             ; 返回 DOS

int9:                                       ; 新的 int9 例程，会被复制到 0:204
	push ax                             ; 保护 ax
	push bx                             ; 保护 bx
	push cx                             ; 保护 cx
	push es                             ; 保护 es

	in al,60h                           ; 从 60H 端口读键盘扫描码
	
	pushf                               ; 压入 flags，模拟中断发生时栈上的内容
	call dword ptr cs:[200h] ;当此中断例程执行时(CS)=0  
	
	cmp al,9eh                          ; 与 9EH 比较
	jne int9ret					;A的通码为1EH，断码为9EH

	mov ax,0b800h                       ; 显存段地址
	mov es,ax                           ; es 指向显存
	mov bx,0                            ; 从屏幕左上角开始
	mov cx,2000                         ; 80×25 = 2000 个字符位置
s:                                          ; 循环体入口
	mov byte ptr es:[bx],'A'            ; 把字符位改成 A，属性字节不动
	add bx,2                            ; 前进一个字符位置
	loop s                              ; 整屏填满
int9ret:                                    ; 返回路径
	pop es                              ; 恢复 es
	pop cx                              ; 恢复 cx
	pop bx                              ; 恢复 bx
	pop ax                              ; 恢复 ax
	iret                                ; 中断返回：弹出 ip、cs、flags
int9end:                                    ; 例程结尾标记，用来计算复制长度
	nop                                 ; 占位

code ends                                   ; 代码段结束
end start                                   ; 汇编结束并指定入口为 start
