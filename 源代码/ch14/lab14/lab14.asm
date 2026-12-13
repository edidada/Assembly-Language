assume cs:code                              ; cs 与代码段 code 对应
code segment                                ; 代码段开始
start:                                      ; 入口标号
	mov ax,0b800h                       ; 显存段地址
	mov es,ax					;es定位显存区

	mov al,9					;指定第 9 单元
	mov di,160*12+31*2			;偏移量
	call printime				;打印日期/时间的十位和个位
	mov byte ptr es:[di],'/'	;打印分隔符
	add di,2					;指向下一个位置
	
	mov al,8                            ; 第 8 号单元：月份
	call printime                       ; 显示年份
	mov byte ptr es:[di],'/'            ; 分隔符 /
	add di,2                            ; 显存前进一个字符
	
	mov al,7                            ; 第 7 号单元：日
	call printime                       ; 显示月份
	add di,2                            ; 前进
	
	mov al,4                            ; 第 4 号单元：时
	call printime                       ; 显示日
	mov byte ptr es:[di],':'            ; 分隔符 :
	add di,2                            ; 前进
	
	mov al,2                            ; 第 2 号单元：分
	call printime                       ; 显示时
	mov byte ptr es:[di],':'            ; 分隔符 :
	add di,2                            ; 前进
	
	mov al,0                            ; 第 0 号单元：秒
	call printime                       ; 显示分
	
	mov ax,4c00h                        ; 准备退出程序
	int 21h                             ; 返回 DOS
;---
;名称：打印日期子程序printime
;参数：端口号、偏移量di
;返回：无
;---
printime:                                   ; 子程序：读一个 CMOS 单元，把 BCD 值拆成两位显示
	push ax                             ; 保护 ax
	push cx                             ; 保护 cx
	push bx                             ; 保护 bx
	push di                             ; 保护 di
	push es                             ; 保护 es
print:                                      ; 子程序内部标号
	out 70h,al                          ; 把单元号写到 70H 端口，选中该 CMOS 单元
	in al,71h                           ; 从 71H 端口读出该单元的 BCD 值
	
	mov ah,al                           ; 高 4 位是十位
	mov cl,4                            ; 移位位数
	shr ah,cl                           ; 右移 4 位，得到十位数字
	and al,00001111b                    ; 低 4 位是个位数字
	
	add ah,30h                          ; 十位转 ASCII
	add al,30h                          ; 个位转 ASCII
	
	mov bx,0b800h                       ; 显存段地址
	mov es,bx                           ; es 指向显存
	
	mov byte ptr es:[di],ah 	;显示日期十位数
	mov byte ptr es:[di+2],al 	;接着显示日期的个位数
	mov bp,sp                           ; bp 指向栈顶，便于改返回地址
	add word ptr [bp+2],4               ; 返回地址再加 4 字节，跳过调用后那条 4 字节的分隔符指令
	pop es                              ; 恢复 es
	pop di                              ; 恢复 di
	pop bx                              ; 恢复 bx
	pop cx                              ; 恢复 cx
	pop ax                              ; 恢复 ax
	ret                                 ; 返回调用者（已跳过那条 4 字节指令）
	
	mov ax,4c00h                        ; 不可达代码
	int 21h                             ; 不可达代码
	
code ends                                   ; 代码段结束
end start                                   ; 汇编结束并指定入口为 start
