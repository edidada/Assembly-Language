# 这段代码的目的：可交互的时钟——刷新时间，`F1` 换颜色，`ESC` 退出

## 一、新增的键盘检测

```asm
call delay
mov ah,1
int 16h          ; 查询键盘缓冲区，不等待；ZF=1 表示无按键
je short clock_ini

mov ah,0
int 16h          ; 真读一个键：al=ASCII，ah=扫描码
cmp ah,1
je clock_out     ; ESC 扫描码 01H
cmp ah,3bH
inc word ptr [bp+4]
jne short clock_ini
```

`int 16h` 的 1 号功能是"**只看不取**"，2 号功能才是取。先查后取，才能做到"没有按键就继续刷新"。

## 二、颜色存在栈上，改一次就变一次

```asm
mov cx,[bp+4]      ; 读颜色
...
inc word ptr [bp+4]   ; F1 时把栈里那份颜色 +1
```

因为 `[bp+4]` 是 `clock` 开头 `push cx` 留下的副本，改它等于**把颜色变成了一个跨迭代的变量**。这和 `lab17` 里"改栈上保存的 `dx`/`cx`"是同一个技巧。

## 三、这里有一个隐蔽的 bug

```asm
cmp ah,3bH
inc word ptr [bp+4]   ; ← inc 会改 ZF！
jne short clock_ini
```

`jne` 判断的是 **`inc` 之后的 ZF**，不是 `cmp` 的结果。`inc` 只有在结果为 0 时才置 ZF=1，所以：

- 绝大多数情况：`inc` 结果非 0 → ZF=0 → 跳回 `clock_ini`，行为"看起来正确"；
- 颜色值恰好 `FFFFH` 时：`inc` 回绕成 0 → ZF=1 → 不跳，直接落进 `clock_out` 退出。

正确写法是把 `inc` 移到 `jne` 之后，或者用 `pushf`/`popf` 保标志。注释里已经写了"运算指令会影响 ZF"，却在下一行自己踩了。

## 四、为什么 `delay` 必须放在 `int 16h` 之前

`int 16h` 的 1 号功能靠 `ZF` 传结果。如果在它之后、`je` 之前插入任何"会改标志"的指令（比如 `delay` 里的 `cmp`），`je` 就会读到错误的 ZF。源码注释也点明了这一点。

## 五、退出路径

```asm
clock_out:
    pop ax / pop bx / pop cx / pop dx / pop ds / pop si / pop bp
    ret
```

和开头的 7 个 `push` 严格对称，`ret` 回到 `start`，再 `4c00h` 退出 DOS。

## 六、怎么验证

```
t2b.exe
; 时间持续刷新；按 F1 颜色变化；按 ESC 退出
```

按其他键也会继续循环（`jne` 跳回），所以不会因为误按而死机。

## 七、目的总结

> **目的：给时钟加上"查询—取键—分发"的交互循环，练 `int 16h` 的 0/1 号功能与标志位依赖。** 它暴露的 `inc` 破坏 `ZF` 问题是本章最值得记住的坑之一。
