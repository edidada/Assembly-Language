assume cs:codesg                            ; cs 与代码段 codesg 对应
dataseg segment                             ; 数据段：一整句全大写的英文
	db "Beginner's All-purpose Symbolic Instruction Code.",0 ; 以 0 结尾的字符串
dataseg ends                                ; 数据段结束
codesg segment                              ; 代码段开始
begin:                                      ; 入口标号
	mov ax, dataseg                     ; 取数据段段地址
	mov ds, ax                          ; ds 指向数据段
	mov si, 0                           ; si 指向字符串首字节
	call letterc                        ; 调用子程序，把其中小写字母转成大写
	mov ax, 4C00h                       ; 准备退出程序
	int 21h                             ; 返回 DOS
	
letterc:                                    ; 子程序：把 ds:si 起的小写字母转大写，直到 0
	push si                             ; 保护调用者的 si
	push cx                             ; 保护调用者的 cx
change:                                     ; 循环体入口
	mov cl,[si]                         ; 取一个字符
	mov ch,0                            ; ch 清零，用 cx 判断是否为 0
	jcxz ok                             ; 是 0 就结束
	cmp byte ptr [si],97                ; 与 97（小写 a）比较
	jb next                             ; 小于 a，不是小写字母，跳过
	cmp byte ptr [si],122               ; 与 122（小写 z）比较
	ja next                             ; 大于 z，不是小写字母，跳过
	and byte ptr [si],11011111B         ; 清 bit5，小写转大写
next:                                       ; 下一个字符
	inc si                              ; 偏移加 1
	jmp short change                    ; 继续处理
ok:                                         ; 字符串结束
	pop cx                              ; 恢复 cx
	pop si                              ; 恢复 si
	ret                                 ; 返回调用者
codesg ends                                 ; 代码段结束
end begin                                   ; 汇编结束并指定入口为 begin
