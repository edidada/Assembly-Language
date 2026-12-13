assume cs:code                              ; cs 与代码段 code 对应
code segment                                ; 代码段开始
s:                                          ; 标号 s
    db 100 dup (0b8h,0,0)                   ; 300 字节：100 条 mov ax,0 的机器码
    jmp s                                   ; 8 位位移的短跳转，距离太远时汇编会报错
    jmp near ptr s                          ; 16 位位移的近跳转，段内任意位置都能到
    jmp far ptr s                           ; 段间跳转，编码为偏移 + 段地址
code ends                                   ; 代码段结束
end s                                       ; 汇编结束并指定入口为 s
