assume cs:code                              ; cs 与代码段 code 对应

code segment                                ; 代码段开始
start:                                      ; 入口标号
	mov ax,0                            ; 中断向量表所在段
	mov es,ax                           ; es 指向 0000H
	mov word ptr es:[7ch*4],200h        ; 7CH 号中断入口偏移设为 200H
	mov word ptr es:[7ch*4+2],0         ; 入口段地址设为 0
	
	mov ax,cs                           ; 源：本程序代码段
	mov ds,ax                           ; ds 指向代码段
	mov si,offset lp                    ; 源偏移：lp 处
	mov ax,0                            ; 目的段：0
	mov es,ax                           ; es 指向 0000H
	mov di,200h                         ; 目的偏移：200H
	mov cx,offset lpend - offset lp     ; 例程字节数
	cld                                 ; 正向复制
	rep movsb                           ; 搬到 0000:0200
	
	mov ax,4c00h                        ; 安装完退出
	int 21h                             ; 返回 DOS
	org 200h                            ; 后续代码的偏移从 200H 起算（例程在 0:200 运行）
lp:                                         ; 例程入口
setscreen:                                  ; 功能分发入口
	jmp short set                       ; 跳过功能号偏移表
	table dw sub1,sub2,sub3,sub4        ; 功能号 0~3 对应的子程序偏移表
set:                                        ; 按功能号分发
	push bx                             ; 保护 bx
	
	cmp ah,3 					;判断功能号是否大于 3
	ja sret                             ; 功能号大于 3 直接返回
	mov bl,ah                           ; 功能号作为表内下标
	mov bh,0                            ; 高字节清零
	add bx,bx 					;根据 ah 中的功能号计算对应子程序在 table 表中的偏移，偏移量为 1 个字
	
	call word ptr table[bx] 	;调用对应的功能子程序
sret:                                       ; 统一返回点
	pop bx                              ; 恢复 bx
	iret                                ; 中断返回
sub1:                                       ; 功能 0：清屏
	push bx                             ; 保护 bx
	push cx                             ; 保护 cx
	push es			;保护现场
	mov bx,0b800h                       ; 显存段地址
	mov es,bx		;es 设置为显存地址
	mov bx,0                            ; 从屏幕左上角开始
	mov cx,2000		;全屏幕 25 行 × 80 列
sub1s:                                      ; 清屏循环
	mov byte ptr es:[bx],' '	;当前字符置为空格
	add bx,2					;下一个字符地址
	loop sub1s                          ; 复制剩余字符
	pop es						;恢复现场
	pop cx                              ; 恢复 cx
	pop bx                              ; 恢复 bx
	ret                                 ; 返回分发程序
sub2:                                       ; 功能 1：设置前景色
	push bx                             ; 保护 bx
	push cx                             ; 保护 cx
	push es                             ; 保护 es

	mov bx,0b800h                       ; 显存段地址
	mov es,bx                           ; es 指向显存
	mov bx,1		;奇数位用来设置字符颜色
	mov cx,2000                         ; 2000 个字符位置
sub2s:                                      ; 循环体入口
	and byte ptr es:[bx],11111000b	;前景色清空
	or es:[bx],al					;设置前景色
	add bx,2						;移到下一个字符颜色属性设置位
	loop sub2s                          ; 继续搬移
                                            ; 恢复 es
	pop es                              ; 恢复 cx
	pop cx                              ; 恢复 bx
	pop bx                              ; 返回分发程序
	ret                                 ; 返回调用者
sub3:                                       ; 功能 2：设置背景色
	push bx                             ; 保护 bx
	push cx                             ; 保护 cx
	push es                             ; 保护 es
	mov cl,4                            ; 移位数
	shl al,cl				;将 al 移动到高四位
	mov bx,0b800h                       ; 显存段地址
	mov es,bx                           ; es 指向显存
	mov bx,1                            ; 从属性字节开始
	mov cx,2000                         ; 2000 个属性字节
sub3s:                                      ; 循环体入口
	and byte ptr es:[bx],10001111b	;清空背景色
	or es:[bx],al					;设置背景色
	add bx,2                            ; 下一个属性字节
	loop sub3s                          ; 整屏改完
	pop es                              ; 恢复 es
	pop cx                              ; 恢复 cx
	pop bx                              ; 恢复 bx
	ret                                 ; 返回分发程序
sub4:                                       ; 功能 3：向上滚动一行
	push cx                             ; 保护 cx
	push si                             ; 保护 si
	push di                             ; 保护 di
	push es                             ; 保护 es
	push ds                             ; 保护 ds
	mov si,0b800h                       ; 显存段地址
	mov es,si                           ; es 指向显存
	mov ds,si                           ; ds 也指向显存，段内搬移
	mov si,160				;ds:si 指向第 n+1 行
	mov di,0				;es:di 指向第 n 行
	cld						;清空方向标志位，使其置为 0，正向传送
	mov cx,24				;共复制 24 行
sub4s:                                      ; 逐行上移
	push cx					;保护循环变量 cx，因为下面传送要重新设置 cx
	mov cx,160				;一行 160 字节(80 字节字符 + 80 字节字符颜色属性)
	rep movsb				;从源地址 ds:si 复制到目标地址 es:di
	pop cx                              ; 恢复行计数
	loop sub4s                          ; 24 行整体上移
	
	mov cx,80							;清空偶数位字符位即可
	mov si,0                            ; 偏移从 0 开始
sub4s1:                                     ; 清空最后一行的循环
	mov byte ptr [160*24+si],' '		;最后一行清空
	add si,2							;移动到下一个字符
	loop sub4s1                         ; 恢复 ds
	
	pop ds                              ; 恢复 ds
	pop es                              ; 恢复 es
	pop di                              ; 恢复 di
	pop si                              ; 恢复 si
	pop cx                              ; 恢复 cx
	ret                                 ; 返回分发程序
lpend:                                      ; 例程结尾标记，用来算长度
	nop                                 ; 占位
	
code ends                                   ; 代码段结束
end start                                   ; 汇编结束并指定入口为 start
