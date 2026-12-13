assume cs:code                              ; cs 与代码段 code 对应

code segment                                ; 代码段开始
start:                                      ; 入口标号
	mov dl,32                           ; 起始列 32
	mov dh,8                            ; 起始行 8
	mov cl,7				;8 行 32 列开始，黑底白字
	call menu                           ; 显示菜单
                                            ; 准备退出程序
	mov ax,4c00h                        ; 返回 DOS
	int 21h                             ; 返回 DOS
	;-----------------------
show_str:                                   ; 在 dh 行、dl 列、用 cl 颜色显示 ds:si 处的字符串
	push si                             ; 保护 si
	push dx                             ; 保护 dx
	push cx                             ; 保护 cx
	push bx                             ; 保护 bx
	push ax                             ; 保护 ax
	
	mov ax,0B800H                       ; 显存段地址
	mov es,ax		;es 关联显存区
	mov bx,0		;偏移地址 bx 初始化为 0
	
	mov al,00A0H	;行偏移计算，只需要 8 位乘法
	mul dh                              ; ax = 00A0H × 行号
	add bx,ax		;不用特殊处理 ah，因为 8 位乘法结果直接覆盖 ax
	
	mov al,0002H	;列偏移计算，只需要 8 位乘法
	mul dl                              ; ax = 0002H × 列号
	add bx,ax                           ; 累加列偏移
	
	mov al,cl		;暂存颜色属性
show_core:			;打印字符核心代码
	mov cl,[si]		;先判断是否以 0 结束
	mov ch,0                            ; cx = 字符值，用来判断是否为 0
	jcxz show_out                       ; 是 0 就结束

	mov es:[bx],cl		;字符写入显存区偶数位
	mov es:[bx+1],al	;字符属性写入显存区奇数位
	
	inc si				;处理数据区下一个字符
	add bx,2			;一次循环写入显存区两个字节
	jmp short show_core                 ; 继续下一个字符
show_out:                                   ; 字符串结束
	pop ax                              ; 恢复 ax
	pop bx                              ; 恢复 bx
	pop cx                              ; 恢复 cx
	pop dx                              ; 恢复 dx
	pop si                              ; 恢复 si
	ret                                 ; 返回调用者


screen_clear:                               ; 清屏子程序
	push bx                             ; 保护 bx
	push cx                             ; 保护 cx
	push es			;保护现场
	mov bx,0b800h                       ; 显存段地址
	mov es,bx		;es 设置为显存地址
	mov bx,0                            ; 从屏幕左上角开始
	mov cx,2000		;全屏幕 25 行 × 80 列
screen_clears:                              ; 清屏循环
	mov byte ptr es:[bx],' '	;当前字符置为空格
	add bx,2					;下一个字符地址
	loop screen_clears                  ; 2000 个位置清完
	pop es						;恢复现场
	pop cx                              ; 恢复 cx
	pop bx                              ; 恢复 bx
	ret                                 ; 返回调用者


menu:                                       ; 菜单子程序：先清屏，再打印 4 行菜单
	jmp short menu_show                 ; 跳过偏移表和字符串
	
	linelabel dw line1,line2,line3,line4 ; 4 个菜单项字符串的偏移表
	line1 db '1)reset pc',0             ; 菜单第 1 项
	line2 db '2)start system',0         ; 菜单第 2 项
	line3 db '3)clock',0                ; 菜单第 3 项
	line4 db '4)set clock',0            ; 菜单第 4 项
menu_show:                                  ; 真正的菜单打印入口
	push es                             ; 保护 es
	push ds                             ; 保护 ds
	push si                             ; 保护 si
	push dx                             ; 保护 dx
	push bx                             ; 保护 bx
	mov bx,cs                           ; cs 就是字符串所在段
	mov ds,bx				;★用到了数据标号，数据段和代码段对齐，方便调用 show_str 子程序★
	mov bx,0				;偏移量初始化
	
	call screen_clear		;清屏
menus:                                      ; 逐行打印
	;以下用 0,2,4,6 作为相对于 line 的偏移，取得对应的字符串的偏移地址，放在 bx 中
	mov si,linelabel[bx]	;mov si,cs:[linelabel+bx]
	call show_str                       ; 打印当前菜单项
	add bx,2				;移动到下一 line
	add dh,2				;下移 2 行开始打印
	cmp bx,6                            ; 4 项共 8 字节，偏移依次为 0/2/4/6
	jna menus				;重复此过程，直至打印完四行
menuout:                                    ; 菜单打印完毕
	pop bx                              ; 恢复 bx
	pop dx                              ; 恢复 dx
	pop si                              ; 恢复 si
	pop ds                              ; 恢复 ds
	pop es                              ; 恢复 es
	ret                                 ; 返回调用者
	;-----------------------
code ends                                   ; 代码段结束
end start                                   ; 汇编结束并指定入口为 start
