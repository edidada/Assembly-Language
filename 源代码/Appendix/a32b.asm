assume cs:code                              ; cs 与代码段 code 对应
code segment                                ; 代码段开始
begin:                                      ; 入口标号
    jmp s                                   ; 不写 ptr：目标超出 ±128 字节，汇编器自动选 near
    jmp near ptr s                          ; 强制用 16 位位移
    jmp far ptr s                           ; 强制用段间跳转
    db 100 dup (0b8h,0,0)                   ; 300 字节填充，把标号 s 推到 8 位位移范围之外
s:                                          ; 跳转目标
	mov ax,2                            ; 跳转落地处
code ends                                   ; 代码段结束
end begin                                   ; 汇编结束并指定入口为 begin
