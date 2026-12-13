assume cs:code                              ; cs 与代码段 code 对应

data segment                                ; 数据段：扇区读写缓冲区
	a db 4000 dup (0)                   ; 4000 字节缓冲区
data ends                                   ; 数据段结束

code segment                                ; 代码段开始
start:                                      ; 入口标号
	mov ax,0                            ; 中断向量表所在段
	mov es,ax                           ; es 指向 0000H
	cli                                 ; 关中断再改向量
	mov word ptr es:[7ch*4],200h        ; 7CH 号中断入口偏移设为 200H
	mov word ptr es:[7ch*4+2],0         ; 入口段地址设为 0
	sti                                 ; 开中断
	
	mov ax,cs                           ; 源：本程序代码段
	mov ds,ax                           ; ds 指向代码段
	mov si,offset lp                    ; 源偏移：lp 处
	mov ax,0                            ; 目的段：0
	mov es,ax                           ; es 指向 0000H
	mov di,200h                         ; 目的偏移：200H
	mov cx,offset lpend - offset lp     ; 例程字节数
	cld                                 ; 正向复制
	rep movsb                           ; 把例程搬到 0000:0200
	
	mov ax,data                         ; 缓冲区所在段
	mov es,ax                           ; es 指向缓冲区段
	mov bx,offset a	;es:bx 指向用于读写的缓冲区
	mov ah,0		;ah=0 读
	mov dx,0		;逻辑扇区号
	int 7ch                             ; 调用 7CH 例程：按 ah=0 读一个逻辑扇区
                                            ; 准备退出程序
	mov ax,4c00h                        ; 返回 DOS
	int 21h                             ; 返回 DOS
	org 200H                            ; 后续代码的偏移从 200H 起算
lp:                                         ; 例程入口
	push bp                             ; 保护 bp
	push ax                             ; 保护 ax
	
	cmp ah,1                            ; 功能号只允许 0（读）和 1（写）
	ja ok					;功能号超出范围则退出
	mov bp,sp                           ; bp 指向栈顶，[bp] 正是刚压入的 ax
	add ah,2                            ; ah：0 读 → 2、1 写 → 3，正好对上 int 13h 的功能号
	mov al,1				;读写扇区数 1
	mov word ptr [bp],ax	;int 13h 功能号 2 读，3 写，而 ah 为 0 读 1 写，二者差 2
	
	call disknum                        ; 把逻辑扇区号换算成 int 13h 要的形式
	
	int 13h					;调用 int 13h 中断例程
ok:                                         ; 返回路径
	pop ax                              ; 恢复 ax（已被改成 int 13h 的功能号）
	pop bp                              ; 恢复 bp
	iret                                ; 中断返回
;------------------------------------
;名称：disknum
;输入：逻辑扇区号 dx
;返回：dh(面号)、dl(驱动器号)、ch(磁道号)、cl(扇区号)
;------------------------------------
disknum:                                    ; 子程序：逻辑扇区号 → 面号/磁道号/扇区号
	jmp short disknum_core              ; 跳过紧跟的常数表
	cst dw 1440,18                      ; 每盘 1440 个逻辑扇区、每道 18 个扇区
disknum_core:                               ; 换算核心
	push bp                             ; 保护 bp
	push dx                             ; 保护 dx
	push cx                             ; 保护 cx
	push bx                             ; 保护 bx
	push ax                             ; 保护 ax

	mov bp,sp                           ; bp 指向栈顶，后面靠固定偏移改写要弹出的寄存器
	mov ax,dx                           ; ax = 逻辑扇区号
	mov dx,0                            ; dx 清零，准备做 32/16 除法
	div word ptr cst[0]                 ; 除以每盘扇区数：ax = 面号，dx = 该面内扇区号
	mov ah,al                           ; 面号挪到高字节
	mov al,0                            ; 低字节清零
	mov word ptr [bp+6],ax		;高 8 位存面号 dh
	and word ptr [bp+6],0FFF0H	;驱动器号 0,A 盘
	
	mov ax,dx					;取余数
	mov dx,0                            ; dx 清零
	div word ptr cst[1]			;商 ax 为磁道号
	mov ah,al                           ; 磁道号挪到高字节
	mov al,0                            ; 低字节清零
	mov word ptr [bp+4],ax		;高 8 位存磁道号 ch
	
	add dx,1					;余数 dx, +1 为扇区号
	add word ptr [bp+4],dx		;低 8 位存扇区号 cl
	
	pop ax                              ; 恢复 ax
	pop bx                              ; 恢复 bx
	pop cx                              ; 恢复 cx
	pop dx                              ; 恢复 dx
	pop bp                              ; 恢复 bp
	ret                                 ; 返回调用者
lpend:                                      ; 例程结尾标记，用来算长度
	nop                                 ; 占位
	
code ends                                   ; 代码段结束
end start                                   ; 汇编结束并指定入口为 start
