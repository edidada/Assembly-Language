# 这段代码的目的：用 `mov` 完成与 `t61b.asm` 相同的搬运，作为对照实验

## 一、逐行拆解

```asm
codesg segment
    dw 0123h,...,0987h   ; 8 个字的数据（偏移 00H~0FH）
start: mov ax,0
       mov ds,ax         ; 源段 = 0000H
       mov bx,0
       mov cx,8
S:     mov ax,[bx]       ; 读 0000:bx → ax
       mov cs:[bx],ax    ; 写 cs:bx
       add bx,2
       loop s
       mov ax,4c00h
       int 21h
codesg ends
end start
```

## 二、和 `t61b.asm` 的对照

| 项目 | `t61b.asm` | `test61.asm` |
| --- | --- | --- |
| 中间介质 | 栈（`push`/`pop`） | 通用寄存器 `ax` |
| 需要栈段/`sp` | 需要，`ss = cs`、`sp = 24H` | 不需要 |
| 每次搬移的指令数 | 2（`push` + `pop`） | 2（`mov` + `mov`） |
| 副作用 | 占用栈空间，`sp` 来回变化 | 覆盖 `ax` 原值 |
| 段前缀 | `pop cs:[bx]` | `mov cs:[bx],ax` |

结论：**两者都属于"借一个临时位置搬字"，代价不同。** 栈的好处是不占用寄存器（编译器保存现场时常用），寄存器的好处是不需要配置 `ss`/`sp`。

## 三、执行结果

`cs:0~15` 被 `0000:0~15` 的内容覆盖（中断向量表开头），原来那 8 个 `0123h…` 数据被抹掉。

## 四、怎么验证

```
debug test61.exe
-d cs:0         ; 执行前
-g
-d cs:0         ; 执行后，前 16 字节已改变
```

## 五、目的总结

> **目的：给出 `t61b.asm` 的 `mov` 版对照，说明"用栈搬"和"用寄存器搬"的取舍。** 它没有栈段，因此 `sp` 保持 DOS 给的值，程序更短、更安全。
