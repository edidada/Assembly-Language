assume cs:codesg                            ; cs 与代码段 codesg 对应

data segment                                ; 数据段：年份、收入、雇员数三组数据
    db '1975','1976','1977','1978','1979','1980','1981','1982','1983' ; 21 年的年份，每 4 字节一年
    db '1984','1985','1986','1987','1988','1989','1990','1991','1992' ; 第 10~19 年
    db '1993','1994','1995'                 ; 最后 3 年
    ;以上是表示 21 年的 21 个字符串
    
    dd 16,22,382,1356,2390,8000,16000,24486,50065,97479,140417,197514 ; 21 年的总收入，每项 4 字节
    dd 345980,590827,803530,1183000,1843000,2759000,3753000,4649000,5937000 ; 后 9 项
    ;以上是表示 21 年公司总收入的 21 个 dword 型数据
    
    dw 3,7,9,13,28,38,130,220,476,778,1001,1442,2258,2793,4037,5635,8226 ; 21 年的雇员数，每项 2 字节
    dw 11542,14430,15257,17800              ; 后 4 项
    ;以上是表示 21 年公司雇员人数的 21 个 word 型数据
data ends                                   ; 数据段结束

table segment                               ; 目标表段：21 行 × 16 字节
	db 21 dup ('year Rev. nu av ')      ; 每行 16 字节：年份 4 + 空格 + 收入 4 + 空格 + 雇员数 2 + 空格 + 人均 2 + 空格
table ends                                  ; 表段结束

stacksg segment stack                       ; 栈段；stack 参数让链接器据此设置 ss:sp
	dw 8 dup (0)                        ; 16 字节栈：4 字节给 A、B 两个变量，其余备用
stacksg ends                                ; 栈段结束

codesg segment                              ; 代码段开始
start:                                      ; 入口标号
	mov ax,table                        ; 目标段地址
	mov es,ax		;es定位到table段
	mov ax,data                         ; 源段地址
	mov ds,ax		;ds定位到data段
	mov ax,stacksg                      ; 取栈段段地址
	mov ss,ax                           ; ss 指向栈段
	mov sp,16		;申请16个字节的栈空间暂存循环变量
	
	mov bp,sp				;设置栈帧，bp指向栈顶
	sub sp,4				;为变量A、B预留空间
	mov word ptr [bp-2],0 	;每行步进2字节变量A归零，注意bp寄存器按内存单元寻址时，如未声明则默认在ss段
	mov word ptr [bp-4],0 	;每行步进4字节变量B归零
	
	mov bx,0		;table行定位变量bx归零
	mov cx,21		;总共处理21个table行
s0:					;处理table行
	push cx			;暂存外层循环变量cx
	mov si,0		;定位每一项中具体元素的变量
	mov cx,4		;年份有4个字节字符
year:				;处理年份(4字节)
	mov di,[bp-4]		;读取步进变量B
	add di,si			;定位si+B，由于[di+si]是不合法的，所以这么写，如果合法的话直接合并成一句就好
	mov al,[di]			;外层循环每循环一次，就后移B个字节从data区取数，即读下一个年份
	mov es:[bx+si],al	;写回字符，写回时si从0开始，因为是新的table行了
	inc si				;后移一个字符
	loop year                           ; 4 个字符抄完
	
blank1:					;处理空格(1字节)
	mov al,' '			;mov al,20h亦可，要al寄存器中转，否则会存在类型没声明的问题
	mov es:[bx+4],al	;写回table段要段前缀es强调，否则就写到data区去了
	
	mov si,0			;定位具体字
	mov cx,2			;收入为2个字4个字节，循环2次
rev:					;处理收入(2字)
	mov di,[bp-4]			;读取步进变量B
	add di,si				;定位si+B，由于[di+si]是不合法的，所以这么写。
	mov ax,[84+di]			;外层循环每循环一次，就后移B个字节从data:84区取数，即读下一个收入
	mov es:[bx+5+si],ax		;写回字，写回时si从0开始，因为是新的table行了
	add si,2				;后移一个字
	loop rev                            ; 4 个字节抄完
	
blank2:                                     ; 收入与雇员数之间的空格
	mov al,' '                          ; 空格字符
	mov es:[bx+9],al                    ; 写在 table 行偏移 9
	
ee:							;处理职工数(1字)
	mov di,[bp-2]			;读取步进变量A
	mov ax,[168+di]			;外层循环每循环一次，就后移A个字节从data:168取数，即读下一年雇员数
	mov es:[bx+10],ax		;写回雇员数（一个字）
	
blank3:                                     ; 雇员数与人均收入之间的空格
	mov al,' '                          ; 空格字符
	mov es:[bx+12],al                   ; 写在行偏移 12
	
av:							;处理人均收入(1字)
	mov di,[bp-4]			;读取步进变量B
	mov ax,[di+84]			;32位被除数，低位存在ax中，外层循环每循环一次，就后移B个字节从data:84取收入
	mov dx,[di+86]			;32位被除数，高位存在dx中，外层循环每循环一次，就后移B个字节从data:86取收入

	mov di,[bp-2]			;读取步进变量A
	div word ptr [168+di]	;除以员工数量
	mov es:[bx+13],ax                   ; 商写到偏移 13，即人均收入

blank4:                                     ; 行尾空格
	mov al,' '                          ; 空格字符
	mov es:[bx+15],al                   ; 写在偏移 15，凑满 16 字节
	
	add bx,16				;步进1行table，bx增加16字节
	add word ptr [bp-2],2	;A变量步进2个字节
	add word ptr [bp-4],4	;B变量步进4个字节
	pop cx					;恢复外层循环cx的值
	loop s0                             ; 21 行全部处理完

	mov ax,4c00H                        ; 准备退出程序
	int 21h                             ; 返回 DOS
codesg ends                                 ; 代码段结束

end start                                   ; 汇编结束并指定入口为 start
