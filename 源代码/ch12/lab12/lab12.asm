assume cs:code                              ; cs 与代码段 code 对应
code segment                                ; 代码段开始
start:                                      ; 入口标号
	;do0安装程序
	mov ax,cs                           ; 源：本程序代码段
	mov ds,ax                           ; ds 指向代码段
	mov si,offset do0 				;设置ds:si指向源地址
	mov ax,0                            ; 目的段：0000H
	mov es,ax                           ; es 指向 0000H
	mov di,200h 					;设置es:di指向目的地址
	mov cx,offset do0end-offset do0 ;设置cx为传输长度
	cld 							;设置传输方向为正
	rep movsb                           ; 把 do0 例程整体复制到 0000:0200
	
	;设置中断向量表
	mov ax,0                            ; 重新把 es 指向 0000H，准备改向量表
	mov es,ax                           ; es = 0
	mov word ptr es:[0*4],200h          ; 0 号中断入口的偏移部分设为 200H
	mov word ptr es:[0*4+2],0           ; 0 号中断入口的段地址设为 0

	mov ax,4c00h                        ; 安装完就退出
	int 21h                             ; 返回 DOS
do0:                                        ; 0 号中断处理程序入口，会被复制到 0:200
	jmp short do0start                  ; 跳过紧跟其后的字符串
	db "divide error!"                  ; 内嵌在代码里的提示文字，共 13 字节
do0start:                                   ; 真正的处理代码入口
	mov ax,cs                           ; cs 就是例程所在的段（0:200 所在段为 0）
	mov ds,ax                           ; ds 指向例程所在段
	mov si,202h 		;设置ds:si指向字符串
	
	mov ax,0b800h                       ; 显存段地址
	mov es,ax                           ; es 指向显存
	mov di,12*160+33*2 	;设置es:di指向显存空间的中间位置
	
	mov cx,13 			;设置cx为字符串长度
s:                                          ; 逐字符写入显存
	mov al,[si]                         ; 取一个字符
	mov es:[di],al                      ; 写入字符位
	inc si                              ; 下一个字符
	add di,2                            ; 显存前进一列
	loop s                              ; 13 个字符写完

	mov ax,4c00h                        ; 处理完直接结束程序（本书版本没有 iret）
	int 21h                             ; 返回 DOS
do0end:                                     ; 例程结尾标记，用来计算复制长度
	nop                                 ; 占位
code ends                                   ; 代码段结束
end start                                   ; 汇编结束并指定入口为 start
