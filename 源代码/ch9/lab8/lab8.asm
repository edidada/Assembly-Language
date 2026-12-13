assume cs:codesg                            ; 声明 cs 与代码段 codesg 对应
codesg segment                              ; 代码段开始

    mov ax,4c00h                            ; 真正的出口：从偏移 0 进入时直接结束程序
    int 21h                                 ; 正好从偏移 0 进入时，由这里返回 DOS
start:                                      ; end start 指定的入口，从这里开始执行
    mov ax,0                                ; ax 清零
s:                                          ; 两个 nop 共占 2 字节，稍后会被改写成一条 jmp short
    nop                                     ; 第 1 个 nop
    nop                                     ; 第 2 个 nop；这两个字节稍后会被 mov cs:[di],ax 覆盖

    mov di,offset s                         ; di 指向 s，即被改写的位置（偏移 8）
    mov si,offset s2                        ; si 指向 s2 处的 jmp short s1（偏移 32）
    mov ax,cs:[si]                          ; 取出 s2 处那条跳转指令的 2 字节机器码 EB F6
    mov cs:[di],ax                          ; 写回 s 处，覆盖两个 nop，形成自修改代码
s0:                                         ; 标号，本例实际从 start 进入，不经过这里
    jmp short s                             ; 跳到 s，执行刚写进去的那条指令
s1:                                         ; 正常返回的落点标号
    mov ax,0                                ; 若直接执行到这里：ax 清零
    int 21h                                 ; ah = 0 是 DOS 的"终止程序"功能，执行到这里就退出
    mov ax,0                                ; 实际执行不到
s2:                                         ; 被复制的跳转指令所在的标号
    jmp short s1                            ; 位移为 F6（-10），是相对 s2 位置算出来的；本条本身从未被执行
    nop                                     ; 占位，使上面的位移仍落在一个字节内
codesg ends                                 ; 代码段结束
end start                                   ; 指定入口为 start
