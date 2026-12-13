# 这段代码的目的：实验 10(1)——用"循环累加"算显存偏移的 `show_str`

## 一、接口约定

```
参数：(dh) 行号 0~24，(dl) 列号 0~79，(cl) 颜色属性，ds:si 指向以 0 结尾的字符串
返回：无
```

`start` 里设 `dh=8, dl=3, cl=2`，显示 `Welcome to masm!`，即第 9 行第 4 列起、黑底绿字。

## 二、偏移不是乘出来的，是加出来的

```asm
mov cl,dh
mov ch,0
sdh: add bx,00A0H    ; 每行 160 字节
     loop sdh        ; 加 dh 次
mov cl,dl
mov ch,0
sdl: add bx,0002H    ; 每列 2 字节
     loop sdl        ; 加 dl 次
```

行号 8 → `8 × 160 = 1280`；列号 3 → `3 × 2 = 6`；合计偏移 `1286 = 0506H`。用循环代替 `mul`，慢但不需要额外寄存器，也不会踩 `mul` 会覆盖 `ax`/`dx` 的坑。

## 三、颜色怎么在 `cl` 被借走后还能用

`cl` 先被拿去当循环计数（`mov cl,dh`、`mov cl,dl`），接着又被拿去装字符（`mov cl,[si]`），颜色值 `02H` 早就没了。作者的解法是**从栈里捞**：

```asm
push si
push ax
push cx        ; 栈顶是颜色 02H（在 cl 里）
...
show:
    ...
    pop ax     ; 弹出的正是刚 push 的 cx，al = 02H
    mov es:[bx+1],al
    push ax     ; 立刻压回，保持栈平衡
```

所以 `ok` 处的 `pop cx` 仍然能拿回颜色副本。这个技巧能用，但很脆——一旦循环体里多一次 `pop`/`push`，栈就错位了。

## 四、必须处理的汇编器差异

```asm
ifdef @Version
option nokeyword:<addr>
endif
```

`addr` 在 MASM 5.x 里可以当标号，在 MASM 6+/JWasm 里是保留字（`addr` 运算符）。文件开头的条件汇编就是为了在本仓库的 JWasm 下也能通过。删掉它，JWasm 会报 `Error A2008: syntax error: addr`。

## 五、怎么验证

```
debug lab10a.exe
-g              ; 屏幕第 9 行第 4 列出现绿色 Welcome to masm!
```

`-u` 时能看到 `sdh`/`sdl` 两个循环，正好印证"偏移是加出来的"。

## 六、目的总结

> **目的：用循环累加替代乘法计算显存偏移，并用"弹栈取颜色"解决 `cl` 被多次借用的问题。** 它是实验 10(1) 的一种解法，与 `cd1`/`lab10c` 里用 `mul` 的版本形成对照。
