assume cs:code                              ; cs 与代码段 code 对应
code segment                                ; 代码段开始
begin:                                      ; 入口标号
    jmp short s                             ; 强制用 8 位位移
    jmp s                                   ; 不写 ptr，由汇编器自动选位移宽度
    jmp near ptr s                          ; 强制用 16 位位移
    jmp far ptr s                           ; 强制用段间跳转
s:                                          ; 跳转目标
    mov ax,0                                ; 跳转落地处
code ends                                   ; 代码段结束
end begin                                   ; 汇编结束并指定入口为 begin
