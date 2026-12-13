; 本书源码使用 MASM 5.x，允许把 "c" 当作段名；
; JWasm/MASM 6+ 默认把它视为保留字，这里恢复为普通标识符。
; @Version 只有 MASM 6+/JWasm 才定义，MASM 5.x 会跳过这条指令。
ifdef @Version                              ; 仅当汇编器定义了 @Version（MASM 6+/JWasm）时进入
option nokeyword:<c>                        ; 取消 c 的保留字身份
endif                                       ; 条件汇编结束

assume cs:code                              ; 只声明 cs，其余段用 assume 之外的显式段前缀

a segment                                   ; a 段：8 个字节
	db 1,2,3,4,5,6,7,8		;定义了8个字节的变量
a ends                                      ; a 段结束

b segment                                   ; b 段：段按 16 字节对齐，所以它在 a 段之后 16 字节处
	db 1,2,3,4,5,6,7,8                  ; b 段也是 8 个字节
b ends                                      ; b 段结束

c segment                                   ; c 段：存放相加结果
	db 0,0,0,0,0,0,0,0                  ; 8 个字节，初值全 0
c ends                                      ; c 段结束

code segment                                ; 代码段开始
start:                                      ; 入口标号
    mov ax,c                                ; 取 c 段段地址
    mov ds,ax		;ds指向c段
    mov ax,a                                ; 取 a 段段地址
    mov es,ax		;es指向a段

    mov bx,0                                ; 偏移从 0 开始
    mov cx,8		;循环8次

    s:                                      ; 循环体入口
    mov dl,es:[bx]                          ; 取 a 段第 bx 个字节
    add [bx],dl                             ; 累加到 c 段（ds 指向 c）
    mov dl,es:[bx+16]                       ; 取 b 段的第 bx 个字节：a+16 正是 b 段的起点
    add [bx],dl                             ; 继续累加到 c 段
    inc bx                                  ; 指向下一个字节
    loop s                                  ; 8 个字节都算完
    
    mov ax,4c00h                            ; 准备退出程序
    int 21h                                 ; 返回 DOS
code ends                                   ; 代码段结束
end start                                   ; 汇编结束并指定入口为 start
