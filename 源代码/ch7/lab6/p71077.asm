assume cs:codesg,ds:datasg                  ; cs、ds 分别对应代码段和数据段

datasg segment                              ; 数据段：4 行，每行 16 字节
db 'ibm             '                       ; 第 1 行，前 3 个字节是待转大写的字母
db 'dec             '                       ; 第 2 行：dec
db 'dos             '                       ; 第 3 行：dos
db 'vax             '                       ; 第 4 行：vax
datasg ends                                 ; 数据段结束

codesg segment                              ; 代码段开始
start:                                      ; 入口标号
    mov ax,datasg                           ; 取数据段段地址
    mov ds,ax                               ; ds 指向数据段
    mov bx,0                                ; bx 是行偏移，每行 16 字节

    mov cx,4                                ; 外层 4 行
s0:                                         ; 外层循环入口
	mov si,0                            ; si 是行内偏移
	mov cx,3                            ; 内层 3 个字母，但这里把外层 cx 覆盖了
S:                                          ; 内层循环体入口
	mov al,[bx+si]                      ; 取一个字母
	and al,11011111b                    ; bit5 清零，转大写
	mov [bx+si],al                      ; 写回
	inc si                              ; 行内偏移加 1
	
	loop s                              ; 内层循环 3 次
	
	add bx,16                           ; 指向下一行
	loop s0                             ; 此时 cx 已被内层清零，loop 会变成 FFFF 次（实验里要修的 bug）
codesg ends                                 ; 代码段结束

end start                                   ; 汇编结束并指定入口为 start
end                                         ; 多余的 end
