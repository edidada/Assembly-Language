assume cs:code                              ; cs 与代码段 code 对应
code segment                                ; 代码段开始
start:                                      ; 入口标号
	mov ax,30                           ; 主程序传入角度 30
	call showsin                        ; 调用子程序显示 sin(30)
showsin:                                    ; 子程序入口
	jmp short show                      ; 跳过后面的偏移表和字符串
	
	table dw ag0,ag30,ag60,ag90,ag120,ag150,ag180 	;字符串偏移地址表
	ag0 db '0',0 									;sin(0)对应的字符串“0”
	ag30 db '0.5',0 								;sin(30)对应的字符串“0.5”
	ag60 db '0.866',0 								;sin(60)对应的字符串“0.866”
	ag90 db '1',0 									;sin(90)对应的字符串“1”
	ag120 db '0.866',0 								;sin(120)对应的字符串“0.866”
	ag150 db '0.5',0 								;sin(150)对应的字符串“0.5”
	ag180 db '0',0 									;sin(180)对应的字符串“0”
show:                                       ; 显示部分入口
	push bx                             ; 保护 bx
	push es                             ; 保护 es
	push si                             ; 保护 si
	mov bx,0b800h                       ; 显存段地址
	mov es,bx                           ; es 指向显存
	
;以下用角度值/30 作为相对于 table 的偏移，取得对应的字符串的偏移地址，放在 bx 中
	mov ah,0				;ax 是主程序传递的角度
	mov bl,30                           ; 除数 30
	div bl					;角度值/30 作为 table 偏移量
	mov bl,al				;取偏移量
	mov bh,0                            ; bh 清零，bx 就是表内偏移
	add bx,bx				;偏移一个字
	mov bx,table[bx]		;mov bx,cs:table[bx]
	
;以下显示 sin(x) 对应的字符串
	mov si,160*12+40*2                  ; 显示位置：第 12 行、第 40 列
shows:                                      ; 逐字符写入显存
	mov ah,cs:[bx]                      ; 从表中取一个字符
	cmp ah,0                            ; 是 0 就结束
	je showret                          ; 字符串结束
	mov es:[si],ah                      ; 写入显存字符位
	inc bx                              ; 表中下一个字符
	add si,2                            ; 显存前进一列
	jmp short shows                     ; 继续
showret:                                    ; 返回路径
	pop si                              ; 恢复 si
	pop es                              ; 恢复 es
	pop bx                              ; 恢复 bx
	ret                                 ; 返回调用者

	mov ax,4c00h                        ; 不可达代码：子程序返回后不会执行到这里
	int 21h                             ; 不可达代码
code ends                                   ; 代码段结束
end start                                   ; 汇编结束并指定入口为 start
