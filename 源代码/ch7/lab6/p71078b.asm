assume cs:codesg, ds:datasg                 ; cs、ds 分别对应代码段和数据段
datasg segment                              ; 数据段：4 行文字 + 1 个暂存单元
    db 'ibm             '                   ; 第 1 行：ibm
    db 'dec             '                   ; 第 2 行：dec
    db 'dos             '                   ; 第 3 行：dos
    db 'vax             '                   ; 第 4 行：vax
    dw 0						;定义一个字，用来暂存cx
datasg ends                                 ; 数据段结束

codesg segment                              ; 代码段开始
start:                                      ; 入口标号
	mov ax,datasg                       ; 取数据段段地址
	mov ds,ax                           ; ds 指向数据段
	mov bx,0                            ; bx 是行偏移
	mov cx,4                            ; 外层 4 行
s0:                                         ; 外层循环入口
	mov ds:[40H],cx		;将外层循环的cx值保存在datasg:40H单元中
	mov si,0                            ; si 是行内偏移
	mov cx,3			;cx设置为内层循环的次数
s:                                          ; 内层循环体入口
	mov al,[bx+si]                      ; 取一个字母
	and al,11011111b                    ; bit5 清零，转大写
	mov [bx+si],al                      ; 写回
	inc si                              ; 行内偏移加 1
	loop s                              ; 内层循环 3 次
	
	add bx,16                           ; 指向下一行
	mov cx,ds:[40H]		;用datasg:40H单元中的值恢复cx 
	loop s0				;外层循环的loop指令将cx中的计数值减1

	mov ax,4c00H                        ; 准备退出程序
	int 21H                             ; 返回 DOS
codesg ends                                 ; 代码段结束
end start                                   ; 汇编结束并指定入口为 start
