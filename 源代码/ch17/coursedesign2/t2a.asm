assume cs:code                              ; cs 与代码段 code 对应
code segment                                ; 代码段开始
start:                                      ; 入口标号
	call clock                          ; 调用读时钟子程序（本例会一直循环，不返回）
	
	mov ax,4c00h                        ; 不可达：准备退出程序
	int 21h                             ; 不可达：返回 DOS
	;-----------------------
clock:                                      ; 读时钟子程序
	jmp short clock_in                  ; 跳过紧跟的字符串模板和单元号表
	format db 'YY/MM/DD HH:MM:SS',0 ;日期、时间字符串模板
	unit_num db 9,8,7,4,2,0			;要读取的单元号
clock_in:                                   ; 主体入口
	push bp                             ; 保护 bp
	push si                             ; 保护 si
	push ds                             ; 保护 ds
	push dx                             ; 保护 dx
	push cx                             ; 保护 cx
	push bx                             ; 保护 bx
	push ax                             ; 保护 ax
clock_ini:                                  ; 循环起点：每次重新初始化
	mov ax,cs                           ; cs 就是数据标号所在段
	mov ds,ax				;★用到了数据标号，将数据段和代码段对齐★
	mov si,0				;单元号数据标号步进变量 si
	mov bx,0				;字符串数据标号步进变量 bx
clock_show:                                 ; 逐个单元读取
	mov al,unit_num[si]		;从数据标号处取得单元号
	out 70h,al				;地址端口写入单元号
	in al,71h				;数据端口读取单元号
	
	mov ah,al				;ah 存放单元号中的内容
	mov cl,4                            ; 移位位数
	shr al,cl				;al 取得十位
	and ah,00001111b		;ah 取得个位
	
	add ax,3030h				;(个位|十位h)转换为字符
	mov word ptr format[bx],ax	;写回字符串
	inc si						;指向下一个单元
	add bx,3					;指向字符串下一个写入位置
	
	cmp si,6                            ; 6 个单元都读完了吗
	jnb clock_ret                       ; 读完就转去显示
	jmp clock_show                      ; 没读完继续
clock_ret:                                  ; 显示阶段
	mov si,offset format	;指向日期/时间字符串位置
	call screen_clear		;清屏
	mov dh,12                           ; 显示行号 12
	mov dl,31				;12 行 31 列居中显示
	mov bp,sp                           ; bp 指向栈顶
	mov cx,[bp+4]			;取得字符颜色
	call show_str			;显示字符串
	
	call delay				;延迟执行指令
	jmp short clock_ini		;循环读取
	
	pop ax                              ; 以下恢复代码实际执行不到（上面 jmp 回 clock_ini）
	pop bx                              ; 恢复 bx
	pop cx                              ; 恢复 cx
	pop dx                              ; 恢复 dx
	pop ds                              ; 恢复 ds
	pop si                              ; 恢复 si
	pop bp                              ; 恢复 bp
	
	ret                                 ; 返回调用者（不可达）
;------------------------------------------------------------------------
;名称：delay
;功能：延迟执行指令
;参数：无
;返回：无  
;------------------------------------------------------------------------
delay:                                      ; 延时子程序
	push ax                             ; 保护 ax
	push dx                             ; 保护 dx
	mov dx,1h ; 循环 10000h 次，读者可以根据自己机器的速度调整循环次数
	mov ax,0                            ; 内层计数初值 0
s1:                                         ; 内层循环
	sub ax,1                            ; ax 减 1
	sbb dx,0                            ; 向 dx 借位
	cmp ax,0                            ; ax 到 0 了吗
	jne s1                              ; 没到 0 继续
	cmp dx,0                            ; dx 到 0 了吗
	jne s1                              ; 没到 0 继续
	pop dx                              ; 恢复 dx
	pop ax                              ; 恢复 ax
	ret                                 ; 返回调用者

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
	mov ch,0                            ; cx = 字符值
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
	loop screen_clears                  ; 清完
	pop es						;恢复现场
	pop cx                              ; 恢复 cx
	pop bx                              ; 恢复 bx
	ret                                 ; 返回调用者


	;-----------------------
code ends                                   ; 代码段结束
end start                                   ; 汇编结束并指定入口为 start
