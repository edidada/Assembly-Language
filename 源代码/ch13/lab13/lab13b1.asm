assume cs:code                              ; 声明 cs 与代码段 code 对应
code segment                                ; 代码段开始
start:                                      ; 入口标号
    mov ax,0                                ; 中断向量表在 0000H 段
    mov es,ax                               ; es 指向向量表
    mov word ptr es:[7ch*4],200h            ; 把 7CH 号中断的入口偏移改为 200H
    mov word ptr es:[7ch*4+2],0             ; 入口段地址改为 0
    mov ax,cs                               ; 源：本程序代码段
    mov ds,ax                               ; ds 指向代码段
    mov si,offset lp                        ; 源偏移：lp 处
    mov ax,0                                ; 目的段：0
    mov es,ax                               ; es 指向 0000H
    mov di,200h                             ; 目的偏移：200H
    mov cx,offset lpend - offset lp         ; 例程字节数
    cld                                     ; 正向复制
    rep movsb                               ; 搬到 0000:0200
    mov ax,4c00h                            ; 安装完退出
    int 21h                                 ; 返回 DOS
lp:                                         ; 例程本体：用 int 7ch 模拟 loop
    push bp                                 ; 保护 bp
    mov bp,sp                               ; bp = 当前 sp，[bp+2] 即 iret 要弹出的 ip
    dec cx                                  ; 计数器减 1
    jcxz ok                                 ; cx 已为 0，不再跳转，正常返回
    add [bp+2],bx                           ; cx 不为 0，把返回地址加上负位移，iret 后回到 s
ok:                                         ; 返回路径
    pop bp                                  ; 恢复 bp
    iret                                    ; 弹出 ip、cs、flags，返回调用者
lpend:                                      ; 例程结尾标记
    nop                                     ; 占位，仅用于计算例程长度
code ends                                   ; 代码段结束
end start                                   ; 指定入口为 start
