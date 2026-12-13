assume cs:codesg                            ; cs 与代码段 codesg 对应
data segment                                ; 数据段：年份、收入、雇员数三个数组
	db '1975','1976','1977','1978','1979','1980','1981','1982','1983' ; 21 年的年份字符串，每 4 字节一年
	db '1984','1985','1986','1987','1988','1989','1990','1991','1992' ; 第 10~19 年
	db '1993','1994','1995'             ; 最后 3 年
	;以上是表示 21 年的 21 个字符串
	dd 16,22,382,1356,2390,8000,16000,24486,50065,97479,140417,197514 ; 21 年的总收入，每项 4 字节，前 12 项
	dd 345980,590827,803530,1183000,1843000,2759000,3753000,4649000,5937000 ; 后 9 项
	;以上是表示 21 年公司总收入的 21 个 dword 型数据
	dw 3,7,9,13,28,38,130,220,476,778,1001,1442,2258,2793,4037,5635,8226 ; 21 年的雇员数，每项 2 字节，前 17 项
	dw 11542,14430,15257,17800          ; 后 4 项
	;以上是表示 21 年公司雇员人数的 21 个 word 型数据
data ends                                   ; 数据段结束

table segment                               ; 目标表段：21 行，每行 16 字节
	db 21 dup ('year Rev. nu av ')      ; 每行预填 16 字节占位，前 4 字节留放年份
table ends                                  ; 表段结束
codesg segment                              ; 代码段开始
start:                                      ; 入口标号
	mov ax,table                        ; 目标段地址
	mov es,ax                           ;es定位到table段
	mov ax,data                         ; 源数据段地址
	mov ds,ax                           ;ds定位到data段
	
	mov cx,21                           ;总共处理21个table行
	mov bx,0                            ;table行定位变量bx归零,利用[bx+idata]定位最终写回的table区地址
	mov si,0                            ;定位两个字节的数据区数组项,利用[si+idata]定位读取的数据区地址
	mov di,0                            ;定位四个字节的数据区数组项,利用[di+idata]定位读取的数据区地址
s0:                                         ;处理table行
year:                                       ;处理年份(4字节)
	mov ax,[di]                         ; 取年份的前 2 字节
	mov es:[bx+0],ax                    ;写回字
	mov ax,[di+2]                       ; 取年份的后 2 字节
	mov es:[bx+2],ax                    ; 写到本行偏移 2，构成 4 字节年份
blank1:                                     ;处理空格(1字节)
	mov byte ptr es:[bx+4],00h          ;写回table段要段前缀es强调，否则就写到data区去了，0作为字符串结尾方便打印
rev:                                        ;处理收入(4字节)
	mov ax,[84+di]                      ;从data:84区取数，即读下一个收入
	mov es:[bx+5],ax                    ;写回字
	mov ax,[86+di]                      ; 取收入的高 16 位
	mov es:[bx+7],ax                    ; 写到本行偏移 7
blank2:                                     ; 收入与雇员数之间的分隔
	mov byte ptr es:[bx+9],00h          ; 填 0：既隔开字段，又作为字符串结束符
ee:                                         ;处理职工数(2字节)
	mov ax,[168+si]                     ;从data:168取数，即读下一年雇员数
	mov es:[bx+10],ax                   ;写回雇员数（2字节）
blank3:                                     ; 雇员数与人均收入之间的分隔
	mov byte ptr es:[bx+12],00h         ; 填 0 隔开字段
av:                                         ;处理人均收入(2字节)
	mov ax,[di+84]                      ;32位被除数，低位存在ax中，外层循环每循环一次，就后移4个字节从data:84取收入
	mov dx,[di+86]                      ;32位被除数，高位存在dx中，外层循环每循环一次，就后移4个字节从data:86取收入
	div word ptr [168+si]               ;除以员工数量
	mov es:[bx+13],ax                   ; 人均收入的商写到本行偏移 13
blank4:                                     ; 行尾的结束符位置
	mov byte ptr es:[bx+15],00h         ; 行尾补 0，方便按字符串打印

	add bx,16                           ;步进1行table，bx增加16字节
	add si,2                            ;步进2字节
	add di,4                            ;步进4字节
	loop s0                             ; 21 行全部填完
	
print_table:                                ; 填表完成后开始打印
	mov ax,table                        ;明显处理过的table区结构更清晰，所以DS移到table段将其作为数据区
	mov ds,ax                           ; ds 改指向 table 段，把表当数据区
	
	mov cx,21                           ; 共 21 行
	mov ax,0                            ; al 兼作行号
	mov si,0                            ; si 在 table 段内逐行移动
s_print:                                    ; 逐行打印的循环入口
	push cx                             ;内层要修改cx的值，不能影响循环变量cx计数

	mov dh,al                           ;打印年份
	mov dl,20                           ; 起始打印列
	mov cl,00000111B                    ;设置黑底白字
	call show_str                       ; 显示年份
	add si,5                            ; 跳过 4 字节年份 + 1 字节 0
	
	add dl,12                           ;打印公司收入
	call show_string2                   ;打印四个字节数据区表示的字符串
	add si,5                            ; 跳过 4 字节收入 + 1 字节 0
	
	add dl,12                           ;打印公司雇员
	call show_string1                   ;打印两个字节数据区表示的字符串
	add si,3                            ; 跳过 2 字节雇员数 + 1 字节 0
	
	add dl,12                           ;打印人均收入
	call show_string1                   ;打印两个字节数据区表示的字符串
	add si,3                            ; 跳过 2 字节人均收入 + 1 字节 0
	
	inc al                              ;年份从下一行开始打印
	pop cx                              ; 恢复外层循环计数
	loop s_print                        ; 打印下一行
	
	mov ax,4c00H                        ; 准备退出程序
	int 21h                             ; 返回 DOS
;---------
;名称：dtoc(改进型)
;功能：将 dword 型数转变为表示十进制数的字符串，字符串以0为结尾符。  
;参数：(ax)=dword型数据的低16位,(dx)=dword型数据的高16位,ds:si指向字符串的首地址 
;返回：无  
;---------
dtoc:                                       ;存储寄存器状态，相关寄存器初始化
	push ax                             ; 保存 ax
	push bx                             ; 保存 bx
	push cx                             ; 保存 cx
	push dx                             ; 保存 dx
	push si                             ; 保存 si
	push di                             ; 保存 di
	mov bx,10                           ; 除数 10
	mov di,0                            ; di 记录数字个数
dtoc_core:                                  ;显示数值核心代码
	mov cx,ax                           ;遇到字符串0证明结尾了
	jcxz dtoc_out                       ; ax 已为 0，所有位取完
	mov cx,10                           ; divdw 的除数
	call divdw                          ; 用 divdw 做 32 位除以 10，避免 div 溢出
	add cx,30H                          ;数字转字符串ASCII码
	push cx                             ;ASCII码压栈
	inc di                              ;统计字符个数
	jmp short dtoc_core                 ; 继续取下一位
dtoc_out:                                   ; 全部位已压栈
	mov cx,di                           ;循环字符个数次
	mov si,0                            ; 从缓冲区首字节写起
	s:                                  ;弹出字符到数据区
	pop [si]                            ; 弹出最高位，写入 ds:si
	inc si                              ; 指向下一个字节
	loop s                              ; 写完全部数字
	mov word ptr [si],0                 ;结尾赋0
	
	pop di                              ; 恢复 di
	pop si                              ; 恢复 si
	pop dx                              ; 恢复 dx
	pop cx                              ; 恢复 cx
	pop bx                              ; 恢复 bx
	pop ax                              ; 恢复 ax
	ret                                 ; 返回调用者
;--------
;名称：show_str  
;功能：在指定的位置，用指定的颜色，显示一个用 0 结束的字符串。  
;参数：(dh)=行号(取值范围 0-24)，(dl)=列号(取值范围 0-79)，(cl)=颜色，ds:si 指向字符串的首地址  
;返回：无  
;--------	
show_str:                                   ; 在 dh 行、dl 列、用 cl 颜色显示 ds:si 处的字符串
	push ax                             ; 保存 ax
	push bx                             ; 保存 bx
	push cx                             ; 保存 cx
	push dx                             ; 保存 dx
	push si                             ; 保存 si
	push di                             ; 保存 di
	push es                             ; 保存 es
show_addr:                                  ; 计算显存中的起始偏移
	mov ax,0B800H                       ; 显存段地址
	mov es,ax                           ;es关联显存区
	mov bx,0                            ;偏移地址bx初始化为0
	
	mov al,00A0H                        ;行偏移计算，只需要8位乘法
	mul dh                              ; ax = 160 × 行号
	add bx,ax                           ;不用特殊处理ah，因为8位乘法结果直接覆盖ax
	
	mov al,0002H                        ;列偏移计算，只需要8位乘法
	mul dl                              ; ax = 2 × 列号
	add bx,ax                           ; 累加列偏移
	
	mov al,cl                           ;暂存颜色属性
show_core:                                  ;打印字符核心代码
	mov cl,[si]                         ;先判断是否以0结束
	mov ch,0                            ; cx = 字符值
	jcxz ok                             ; 是 0 就结束

	mov es:[bx],cl                      ;字符写入显存区偶数位
	mov es:[bx+1],al                    ;字符属性写入显存区奇数位
	
	inc si                              ;处理数据区下一个字符
	add bx,2                            ;一次循环写入显存区两个字节
	jmp short show_core                 ; 继续下一个字符
ok:                                         ; 字符串结束
	pop es                              ; 恢复 es
	pop di                              ; 恢复 di
	pop si                              ; 恢复 si
	pop dx                              ; 恢复 dx
	pop cx                              ; 恢复 cx
	pop bx                              ; 恢复 bx
	pop ax                              ; 恢复 ax
	ret                                 ; 返回调用者
;-------
;名称：divdw
;功能：进行不会产生溢出的除法运算，被除数为 dword 型，除数为 word 型，结果为 dword 型。
;参数：(ax)=dword 型数据的低 16 位,(dx)=dword 型数据的高 16 位,(cx)=除数
;返回：(dx)=结果的高 16 位,(ax)=结果的低 16 位,(cx)=余数
;-------
divdw:                                      ;保存寄存器状态
	push ax                             ; 保存 ax
	push cx                             ; 保存 cx
	push dx                             ; 保存 dx
	push bp                             ; 保存 bp
divdw_core:                                 ;防溢出除法程序的核心代码
	mov bp,sp                           ;bp置于栈顶
	mov ax,[bp+2]                       ;读取高16位dx
	mov dx,0                            ;高16位要置零，因为在求的是H/N，而非X/N
	div word ptr [bp+4]                 ;H/N,ax存商，dx存余数
	mov [bp+2],ax                       ;商写回原来的高16位dx
	
	mov ax,[bp+6]                       ;取低16位L，之前rem(H/N)恰好存储在dx里，作为高16位，不用额外处理了
	div word ptr [bp+4]                 ;ax存商，dx存余数
	mov [bp+6],ax                       ;商写回原来的低16位ax
	mov [bp+4],dx                       ;余数写回原来的cx
divdw_out:                                  ;还原寄存器状态
	pop bp                              ; 恢复 bp
	pop dx                              ; dx = 商的高 16 位
	pop cx                              ; cx = 余数
	pop ax                              ; ax = 商的低 16 位
	ret                                 ; 返回调用者
;---------------------
;名称：show_string2、show_string1
;功能：将四个字节或两个字节的table数据区里的数据转换为字符串并打印出来。  
;参数：ds:si 指向需要处理的数据区的首地址  
;返回：无  
;---------------------
show_string2:                               ;处理4字节字符串
	push ds                             ; 保存调用者的 ds
	push es                             ;这里es和ds区要调换一下，ds作为数据区暂存转换后的数据，尽量保障table区结构完整
	push ax                             ; 保存 ax
	push dx                             ; 保存 dx
	mov ax,data                         ; dtoc 需要 ds 指向可写的缓冲区
	mov ds,ax                           ; ds 指向 data 段
	mov ax,table                        ; 原 table 段地址
	mov es,ax                           ; es 指回 table 段
	mov ax,es:[si]                      ; 取 4 字节数据的低 16 位
	mov dx,es:[si+2]                    ; 取高 16 位
	call dtoc                           ;因为dtoc是从数据区取数的，所以之前我们要将ds设为data
	pop dx                              ; 恢复 dx
	pop ax                              ; 恢复 ax
	push si                             ; 保存 table 内的偏移
	mov si,0                            ; dtoc 从缓冲区 0 开始写
	call show_str                       ; 打印转换结果
	pop si                              ; 恢复 table 内的偏移
	pop es                              ; 恢复 es
	pop ds                              ; 恢复 ds
	ret                                 ; 返回调用者
show_string1:                               ;处理2字节字符串
	push ds                             ; 保存调用者的 ds
	push es                             ; 保存 es
	push ax                             ; 保存 ax
	push dx                             ; 保存 dx
	mov ax,data                         ; dtoc 需要 ds 指向可写的缓冲区
	mov ds,ax                           ; ds 指向 data 段
	mov ax,table                        ; 原 table 段地址
	mov es,ax                           ; es 指回 table 段
	mov ax,es:[si]                      ; 取 2 字节数据
	mov dx,0                            ;数据只占2个字节时，默认高位为0。
	call dtoc                           ; 转换为字符串
	pop dx                              ; 恢复 dx
	pop ax                              ; 恢复 ax
	push si                             ; 保存 table 内的偏移
	mov si,0                            ; dtoc 从缓冲区 0 开始写
	call show_str                       ; 打印转换结果
	pop si                              ; 恢复 table 内的偏移
	pop es                              ; 恢复 es
	pop ds                              ; 恢复 ds
	ret                                 ; 返回调用者
codesg ends                                 ; 代码段结束
end start                                   ; 汇编结束并指定入口为 start
