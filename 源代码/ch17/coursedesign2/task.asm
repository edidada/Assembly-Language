assume cs:code                              ; cs 与代码段 code 对应
data segment                                ; 数据段：字符栈与日期时间数据区
	db 32 dup (0)		;日期/时间数据存放区，输入格式：YYMMDDHHMMSS
data ends                                   ; 数据段结束
stack segment stack                         ; 栈段
	db 32 dup (0)                       ; 32 字节栈空间
stack ends                                  ; 栈段结束
code segment                                ; 代码段开始
start:                                      ; 入口标号：显示菜单并等待按键
	mov dh,8                            ; 菜单起始行 8
    mov dl,32                               ; 菜单起始列 32
	mov ax,data                         ; 取数据段段地址
	mov ds,ax                           ; ds 指向数据段
	mov cx,7                            ; 颜色 7：黑底白字
	call menu                           ; 显示菜单

	mov ah,0                            ; 0 号功能：等待按键
	int 16h                             ; 读一个按键，ASCII 在 al
	call setscreen                      ; 按功能号调用对应功能（本程序不返回）
	
	jmp short start                     ; 循环回菜单
	mov ax,4c00h                        ; 不可达：准备退出程序
	int 21h                             ; 不可达：返回 DOS
;------------------------------------------------------------------------
;名称：show_str  
;功能：在指定的位置，用指定的颜色，显示一个用 0 结束的字符串。  
;参数：(dh)=行号(取值范围 0~24)，(dl)=列号(取值范围 0~79)，(cl)=颜色，ds:si 指向字符串的首地址  
;返回：无  
;------------------------------------------------------------------------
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
;------------------------------------------------------------------------
;名称：screen_clear
;功能：全屏幕字符用空格填充，而字符颜色属性保持不变。  
;参数：无
;返回：无  
;------------------------------------------------------------------------
screen_clear:                               ; 清屏子程序：字符全换空格，属性不变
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
;------------------------------------------------------------------------
;名称：menu
;功能：显示菜单栏目  
;参数：(dh)=行号(取值范围 0~24)，(dl)=列号(取值范围 0~79)，(cl)=颜色
;返回：无  
;------------------------------------------------------------------------
menu:                                       ; 显示菜单子程序
	jmp short menu_show                 ; 跳过偏移表和 4 条字符串
	
	linelabel dw line1,line2,line3,line4 ; 4 个菜单项的偏移表
	line1 db '1)reset pc',0             ; 菜单第 1 项
	line2 db '2)start system',0         ; 菜单第 2 项
	line3 db '3)clock',0                ; 菜单第 3 项
	line4 db '4)set clock',0            ; 菜单第 4 项
menu_show:                                  ; 真正的打印入口
	push es                             ; 保护 es
	push ds                             ; 保护 ds
	push si                             ; 保护 si
	push dx                             ; 保护 dx
	push bx                             ; 保护 bx
	mov bx,cs                           ; cs 就是字符串所在段
	mov ds,bx				;★用到了数据标号，数据段和代码段对齐，方便调用 show_str 子程序★
	mov bx,0				;偏移量初始化
	
	call screen_clear		;清屏
menus:                                      ; 逐行打印
	;以下用 0,2,4,6 作为相对于 line 的偏移，取得对应的字符串的偏移地址，放在 bx 中
	mov si,linelabel[bx]	;等价于 mov si,cs:[linelabel+bx]
	call show_str                       ; 打印当前菜单项
	add bx,2				;移动到下一 line
	add dh,2				;下移 2 行开始打印
	cmp bx,6                            ; 4 项共 8 字节
	jna menus				;重复此过程，直至打印完四行
menuout:                                    ; 菜单打印完毕
	pop bx                              ; 恢复 bx
	pop dx                              ; 恢复 dx
	pop si                              ; 恢复 si
	pop ds                              ; 恢复 ds
	pop es                              ; 恢复 es
	ret                                 ; 返回调用者
;------------------------------------------------------------------------
;名称：setscreen
;功能：调用菜单栏目对应功能  
;参数：扫描码-功能号(ah)
;返回：无  
;------------------------------------------------------------------------
setscreen:                                  ; 按功能号分发
	jmp short set                       ; 跳过函数表
	table dw 0,reset_pc,start_system,clock,set_clock	;预留 0 号位，方便和按键对应
set:                                        ; 分发入口
	push bx                             ; 保护 bx
	push ax                             ; 保护 ax
	sub al,30h				;将 int 16h 传递的 al 中的 ASCII 码转化为数值
	cmp al,4 				;判断按键是否大于 4
	ja setret                           ; 功能号大于 4 直接返回
	mov bl,al                           ; 功能号作为表内下标
	mov bh,0                            ; 高字节清零
	add bx,bx 				;根据 ah 中的功能号计算对应子程序在 table 表中的偏移，偏移量为 1 个字
	call word ptr table[bx] ;调用对应的功能子程序
setret:                                     ; 统一返回点
	pop ax                              ; 恢复 ax
	pop bx                              ; 恢复 bx
	ret                                 ; 返回调用者
;------------------------------------------------------------------------
;名称：reset_pc
;功能：重启 pc 机
;参数：扫描码-功能号(ah)
;返回：无  
;------------------------------------------------------------------------
reset_pc:                                   ; 功能 1：重启 PC
	mov ax,0ffffH                       ; 段地址 FFFFH
	push ax                             ; 压栈
	mov ax,0H                           ; 偏移 0000H
	push ax                             ; 压栈
	retf                                ; 段间返回：跳到 FFFF:0000 执行
;------------------------------------------------------------------------
;名称：start_system
;功能：引导现有操作系统
;参数：扫描码-功能号(ah)
;返回：无  
;------------------------------------------------------------------------
start_system:                               ; 功能 2：引导硬盘上的操作系统
	mov ax,0                            ; 缓冲区段地址 0
	mov es,ax                           ; es = 0
	mov bx,7c00h	;es:bx 指向将写入磁盘的数据

	mov al,1		;(al)写入扇区数
	mov ch,0		;(ch)磁道号
	mov cl,1		;(cl)扇区号
	mov dl,80h		;(dl)驱动器号，80h 为 C 盘
	mov dh,0		;(dh)面号

	mov ah,2		;int 13h 的功能号(2 表示读扇区)
	int 13h                             ; 调用 int 13h 读第一个扇区
	
	mov ax,0                            ; 段地址 0
	push ax                             ; 压栈
	mov ax,7c00h                        ; 偏移 7C00H
	push ax                             ; 压栈
	retf				;将 CS:IP 指向 0:7c00
;------------------------------------------------------------------------
;名称：clock(动态显示 + 热键控制)
;功能：显示当前日期、时间，显示格式:年/月/日 时:分:秒
;参数：扫描码-功能号(ah)，ESC 退出，F1 改变颜色
;返回：无  
;------------------------------------------------------------------------
clock:                                      ; 功能 3：显示时钟（ESC 退出、F1 换色）
	jmp short clock_in                  ; 跳过模板和单元号表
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
	call screen_clear		;清屏
clock_ini:                                  ; 循环起点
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
	
	add ax,3030h				;(个位|十位 h)转换为字符
	mov word ptr format[bx],ax	;写回字符串
	inc si						;指向下一个单元
	add bx,3					;指向字符串下一个写入位置
	
	cmp si,6                            ; 6 个单元都读完了吗
	jnb clock_ret                       ; 读完就转去显示
	jmp clock_show                      ; 没读完继续
clock_ret:                                  ; 显示阶段
	mov si,offset format	;指向日期/时间字符串位置
	mov dh,12                           ; 显示行 12
	mov dl,31				;12 行 31 列居中显示
	mov bp,sp                           ; bp 指向栈顶
	mov cx,[bp+4]			;取得字符颜色
	call show_str			;显示字符串
	
	mov ah,1				;1 号功能：查询键盘缓冲区，对键盘进行扫描但不等待，并设置标志寄存器中的 ZF
	int 16h					;ZF=0，表示有键盘操作，AL 中存放当前输入的 ASCII 码，AH 存放输入字符的扩展码
	je short clock_ini		;若 ZF=1，表示无键盘输入，则循环读取(可以省去 cmp 步骤，因为本质上 je 就是查 ZF)
	
	mov ah,0				;0 号功能：从键盘读数据并存于 al 中
	int 16h                             ; 取按键的扩展码
	cmp ah,1				;按下 ESC 键退出
	je clock_out                        ; ESC 退出
	cmp ah,3bH				;按下 F1 键改变颜色
	jne short clock_ini		;其他按键也是继续循环
	inc word ptr [bp+4]		;改变字符颜色属性
	and word ptr [bp+4],07H	;改变前景色
	jmp short clock_ini                 ; 配色后继续循环
clock_out:                                  ; 退出路径
	pop ax                              ; 恢复 ax
	pop bx                              ; 恢复 bx
	pop cx                              ; 恢复 cx
	pop dx                              ; 恢复 dx
	pop ds                              ; 恢复 ds
	pop si                              ; 恢复 si
	pop bp                              ; 恢复 bp
	ret                                 ; 返回调用者
;------------------------------------------------------------------------
;名称：set_clock
;功能：修改当前日期、时间，显示格式:YYMMDDHHMMSS
;参数：扫描码-功能号(ah)，键盘输入日期、时间
;返回：无
;------------------------------------------------------------------------
set_clock:                                  ; 功能 4：修改日期时间
	push di                             ; 保护 di
	push bx                             ; 保护 bx
	push ax                             ; 保护 ax
	call screen_clear		;清屏
	call getstr                         ; 读取 12 位数字
	mov di,5                            ; 从最后一个单元号（秒）开始
	mov ah,1		;0 出栈
	call charstack                      ; 先弹掉结束符
setclock_in:                                ; 每两个数字写回一个单元
	mov ah,1		;出栈功能号 1
	call charstack 	;字符出栈，输出内容到 al
	sub al,30h		;个位 ASCII 码转换为 BCD 码
	mov bl,al		;低 4 位暂存个位 al
	
	mov ah,1                            ; 再取一个数字（十位）
	call charstack                      ; 出栈到 al
	sub al,30h                          ; ASCII 转数值
	shl al,1                            ; 左移 1 位
	shl al,1                            ; 左移 2 位
	shl al,1                            ; 左移 3 位
	shl al,1                            ; 左移 4 位，变成十位
	or bl,al		;高 4 位再存十位
	
	mov al,unit_num[di]                 ; 取当前单元号
	out 70h,al                          ; 选中 CMOS 单元
	mov al,bl                           ; BCD 值
	out 71h,al                          ; 写回
	
	cmp di,0                            ; 6 个单元写完了吗
	je setclock_ret                     ; 写完就返回
	dec di                              ; 换上一个单元
	jmp setclock_in                     ; 继续
setclock_ret:                               ; 返回路径
	pop ax                              ; 恢复 ax
	pop bx                              ; 恢复 bx
	pop di                              ; 恢复 di
	ret                                 ; 返回调用者
;------------------------------------------------------------------------
;子程序：接收字符串输入的子程序 getstr
;参数说明：(ah)=功能号，0 表示入栈，1 表示出栈，2 表示显示；
;返回：无；
;ds:si 指向字符栈空间；
;------------------------------------------------------------------------
getstr:                                     ; 接收字符串输入子程序
	push ax                             ; 保护 ax
getstrs:                                    ; 读键循环
	mov ah,0                            ; 0 号功能：读一个字符
	int 16h			;读取缓冲区的字符
	cmp al,20h                          ; 与 20H 比较
	jb nochar 		;ASCII 码小于 20h，说明不是字符
	mov ah,0                            ; 功能 0：字符入栈
	call charstack 	;字符入栈
	mov ah,2                            ; 功能 2：显示栈中字符
	call charstack 	;显示栈中的字符
	jmp getstrs                         ; 继续读键
nochar:                                     ; 非打印字符
	cmp ah,0eh		;退格键的扫描码
	je backspace                        ; 退格
	cmp ah,1ch		;Enter 键的扫描码
	je enter                            ; 回车
	jmp getstrs                         ; 其它键忽略
backspace:                                  ; 退格处理
	mov ah,1                            ; 功能 1：出栈
	call charstack 	;字符出栈
	mov ah,2                            ; 功能 2：重新显示
	call charstack 	;显示栈中的字符
	jmp getstrs                         ; 继续读键
enter:                                      ; 回车处理
	mov al,0                            ; 0 作为结束符
	mov ah,0                            ; 功能 0：入栈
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
charstack:                                  ; 字符栈：入栈、出栈、显示
	jmp short charstart                 ; 跳过函数表和栈顶变量
	subfun dw charpush,charpop,charshow ; 功能号 0/1/2 对应的子程序偏移表
	top dw 0							;栈顶
charstart:                                  ; 分发入口
	push bx                             ; 保护 bx
	push dx                             ; 保护 dx
	push di                             ; 保护 di
	push es                             ; 保护 es

	cmp ah,2				;功能号超出范围则跳出程序
	ja sret                             ; 功能号超出范围则返回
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
	mov dh,0                            ; 高字节清零
	add di,dx					;计算显示字符偏移量 行×160+列×2

	mov bx,0                            ; bx 从栈底开始
charshows:                                  ; 逐字符显示
	cmp bx,top					;检查栈是否为空
	jne noempty                         ; 还有字符就显示
	mov byte ptr es:[di],' '            ; 空栈时把当前位置清成空格
	jmp sret					;若为空，则打印空格符(下一个字符位置清屏)后退出
noempty:                                    ; 栈里还有字符
	mov al,[si][bx]                     ; 取出一个字符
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
	
code ends                                   ; 代码段结束
end start                                   ; 汇编结束并指定入口为 start
