assume cs:code                              ; cs 与代码段 code 对应
data segment                                ; 数据段：字符栈空间
	db 32 dup (0)                       ; 32 字节的栈空间，存放输入字符
data ends                                   ; 数据段结束
code segment                                ; 代码段开始
start:                                      ; 入口标号
	mov dh,12                           ; 显示行 12
	mov dl,31                           ; 显示列 31
	mov ax,data                         ; 取数据段段地址
	mov ds,ax                           ; ds 指向数据段，si 保持 0 即栈底
	call getstr                         ; 调用接收字符串子程序
	
	mov ax,4c00h                        ; 准备退出程序
	int 21h                             ; 返回 DOS
	;-----------------------
;------------------------------------------------------------------------
;子程序：接收字符串输入的子程序 getstr
;参数说明：(ah)=功能号，0 表示入栈，1 表示出栈，2 表示显示；
;返回：无；
;ds:si 指向字符栈空间；
;------------------------------------------------------------------------
getstr:                                     ; 接收字符串子程序：读键、入栈、显示，直到回车
	push ax                             ; 保护 ax
getstrs:                                    ; 读键循环
	mov ah,0                            ; 0 号功能：从键盘读一个字符
	int 16h			;读取缓冲区的字符
	cmp al,20h                          ; 与 20H 比较
	jb nochar 		;ASCII 码小于 20h，说明不是字符
	mov ah,0                            ; 功能 0：字符入栈
	call charstack 	;字符入栈
	mov ah,2                            ; 功能 2：显示栈中字符
	call charstack 	;显示栈中的字符
	jmp getstrs                         ; 继续读键
nochar:                                     ; 非打印字符的处理
	cmp ah,0eh		;退格键的扫描码
	je backspace                        ; 是退格就删一个字符
	cmp ah,1ch		;Enter 键的扫描码
	je enter                            ; 是回车就结束输入
	jmp getstrs                         ; 继续读键
backspace:                                  ; 退格处理
	mov ah,1                            ; 功能 1：字符出栈
	call charstack 	;字符出栈
	mov ah,2                            ; 重新显示栈中内容
	call charstack 	;显示栈中的字符
	jmp getstrs                         ; 继续读键
enter:                                      ; 回车处理
	mov al,0                            ; 0 作为字符串结束符
	mov ah,0                            ; 功能 0：把 0 压入字符栈
	call charstack 	;0 入栈，作为字符串结尾
	mov ah,2                            ; 功能 2：显示
	call charstack 	;显示栈中的字符
	pop ax                              ; 恢复 ax
	ret                                 ; 返回调用者
;------------------------------------------------------------------------
;子程序：字符栈 charstack 的入栈、出栈和显示 
;参数说明：(ah)=功能号，0 表示入栈，1 表示出栈，2 表示显示；
;ds:si 指向字符栈空间；
;对于 0 号功能：(al)=入栈字符；
;对于 1 号功能：(al)=返回的字节；
;对于 2 号功能：(dh)、(dl)=字符串在屏幕上显示的行、列位置。
;------------------------------------------------------------------------
charstack:                                  ; 字符栈：按 ah 分发入栈、出栈、显示
	jmp short charstart                 ; 跳过紧跟的函数表和栈顶变量
	subfun dw charpush,charpop,charshow ; 功能号 0/1/2 对应的偏移表
	top dw 0							;栈顶
charstart:                                  ; 分发入口
	push bx                             ; 保护 bx
	push dx                             ; 保护 dx
	push di                             ; 保护 di
	push es                             ; 保护 es

	cmp ah,2				;功能号超出范围则跳出程序
	ja sret                             ; 功能号超范围则返回
	mov bl,ah				;bx 读取数据标号偏移量 = 功能号*2
	mov bh,0                            ; 高字节清零
	add bx,bx                           ; 每个偏移 2 字节
	jmp word ptr subfun[bx]	;跳转执行子程序
charpush:                                   ; 功能 0：入栈
	mov bx,top				;从 top 位置开始入栈
	mov [si][bx],al			;等价于 mov [si+bx],al
	inc top					;先入栈，再 top++ 说明 top 指向的是栈顶元素后一个位置
	jmp sret                            ; 统一返回
charpop:                                    ; 功能 1：出栈
	cmp top,0				;检测是否为空，空则退出
	je sret                             ; 栈空直接返回
	dec top					;top 指针先减少，指向栈顶元素后再出栈
	mov bx,top                          ; 指向栈顶元素
	mov al,[si][bx]			;al 存放字符栈弹出的元素
	jmp sret                            ; 统一返回
charshow:                                   ; 功能 2：显示栈中字符
	mov bx,0b800h                       ; 显存段地址
	mov es,bx                           ; es 指向显存
	mov al,160                          ; 每行 160 字节
	mov ah,0                            ; 8 位乘法要求 ah=0
	mul dh                              ; ax = 160 × 行号
	mov di,ax                           ; 行偏移
	add dl,dl                           ; 列号 × 2
	mov dh,0                            ; 高字节清零，dx = 列偏移
	add di,dx					;计算显示字符偏移量 行×160+列×2

	mov bx,0                            ; bx 从栈底开始
charshows:                                  ; 逐字符显示
	cmp bx,top					;检查栈是否为空
	jne noempty                         ; 还有字符就显示
	mov byte ptr es:[di],' '            ; 空栈时清成空格
	jmp sret					;若为空，则打印空格符(下一个字符位置清屏)后退出
noempty:                                    ; 有字符
	mov al,[si][bx]                     ; 取字符
	mov es:[di],al				;不为空则取出栈顶元素并显示
	mov byte ptr es:[di+2],' '	;下一个字符置为空格(下一个字符位置清屏)
	inc bx						;移动到下一个元素
	add di,2					;移动到下一个字符位置
	jmp charshows                       ; 继续下一个
sret:                                       ; 统一返回点
	pop es                              ; 恢复 es
	pop di                              ; 恢复 di
	pop dx                              ; 恢复 dx
	pop bx                              ; 恢复 bx
	ret                                 ; 返回调用者


	;-----------------------
code ends                                   ; 代码段结束
end start                                   ; 汇编结束并指定入口为 start
