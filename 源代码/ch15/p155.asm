assume cs:code                              ; cs 与代码段 code 对应

stack segment                               ; 栈段
	db 128 dup (0)                      ; 128 字节栈空间
stack ends                                  ; 栈段结束

code segment                                ; 代码段开始
start:                                      ; 入口标号
	mov ax,stack                        ; 取栈段段地址
	mov ss,ax                           ; ss 指向栈段
	mov sp,128                          ; sp 指向栈顶
	
	push cs                             ; 把 cs 压栈
	pop ds                              ; 弹出到 ds，省掉一条 mov

	mov ax,0                            ; 目的段：0000H
	mov es,ax                           ; es 指向 0000H

	mov si,offset int9 					;设置ds:si指向源地址
	mov di,204h      					;设置es:di指向目的地址
	mov cx,offset int9end-offset int9 	;设置cx为传输长度
	cld              					;设置传输方向为正
	rep movsb                           ; 把新的 int9 复制到 0000:0204

	push es:[9*4]                       ; 保存旧 int9 入口的偏移
	pop es:[200h]                       ; 存到 0000:0200
	push es:[9*4+2]                     ; 保存旧 int9 入口的段地址
	pop es:[202h]                       ; 存到 0000:0202

	cli                                 ; 关中断
	mov word ptr es:[9*4],204h          ; 新入口偏移设为 204H
	mov word ptr es:[9*4+2],0           ; 新入口段地址设为 0
	sti                                 ; 开中断

	mov ax,4000h                        ; 结束程序（ah=40H）
	int 21h                             ; 返回 DOS

int9:                                       ; 新的 int9 例程
	push ax                             ; 保护 ax
	push bx                             ; 保护 bx
	push cx                             ; 保护 cx
	push es                             ; 保护 es

	in al,60h                           ; 读键盘扫描码
	
	pushf                               ; 压入 flags
	call dword ptr cs:[200h] ;当此中断例程执行时(CS)=0  
	
	cmp al,3bh                          ; 与 F1 的通码 3BH 比较
	jne int9ret 			;F1的扫描码为3bh  

	mov ax,0b800h                       ; 显存段地址
	mov es,ax                           ; es 指向显存
	mov bx,1                            ; 从属性字节（奇数字节）开始
	mov cx,2000                         ; 2000 个字符位置
s:                                          ; 循环体入口
	inc byte ptr es:[bx]                ; 属性值加 1，整屏颜色改变
	add bx,2                            ; 跳到下一个属性字节
	loop s                              ; 整屏改完
int9ret:                                    ; 返回路径
	pop es                              ; 恢复 es
	pop cx                              ; 恢复 cx
	pop bx                              ; 恢复 bx
	pop ax                              ; 恢复 ax
	iret                                ; 中断返回
int9end:                                    ; 例程结尾标记
	nop                                 ; 占位

code ends                                   ; 代码段结束
end start                                   ; 汇编结束并指定入口为 start
