# 这段代码的目的：让时钟自己刷新——`t2` 加一个 `delay`，变成常驻秒表

## 一、和 `t2` 的唯一结构差别

`t2` 显示一次就 `ret`；`t2a` 在显示完之后：

```asm
clock_ret:
    ...show_str...
    call delay
    jmp short clock_ini    ; 回到循环起点，重新读 CMOS
```

`clock_ini` 这个标号是故意的：它只重置 `ds`、`si`、`bx`，**不会重复执行 `push`**。所以整个 `clock` 只压一次栈，循环多少次栈都是平衡的。

## 二、`delay` 的写法

```asm
mov dx,1h
mov ax,0
s1: sub ax,1
    sbb dx,0
    cmp ax,0
    jne s1
    cmp dx,0
    jne s1
```

`dx:ax = 0001:0000H = 65536`，每次减 1，跑完约几十毫秒（DOSBox 里视主机速度而定）。这是 8086 上"空转延时"的标准写法：**没有定时器，就靠减法消耗时间**。

## 三、为什么退出码变成不可达

```asm
call clock
mov ax,4c00h
int 21h
```

`clock` 内部 `jmp clock_ini` 永不返回，所以 `start` 里那两条退出指令、以及 `clock` 末尾的 `pop`/`ret` 全部成了死代码。程序只能靠**关掉 DOSBox** 或 Ctrl+C 结束——这也是 `t2b` 要加键盘检测的原因。

## 四、刷新时的闪烁

每轮都先 `screen_clear` 再 `show_str`，所以能看到明显的"清屏—重画"闪烁。要减少闪烁可以只覆盖那 19 个字符的位置，不清整屏。

## 五、同样存在的颜色问题

```asm
mov bp,sp
mov cx,[bp+4]
```

`[bp+4]` 是 `clock` 自己 `push cx` 的副本，而 `start` 没设 `cx`，颜色是随机值。三份 `clock`（`t2`/`t2a`/`t2b`）都继承了这个瑕疵。

## 六、怎么验证

```
t2a.exe
; 时间每秒左右刷新一次，秒数递增
```

把 `mov dx,1h` 改成 `mov dx,2h` 可以让刷新更慢，方便观察。

## 七、目的总结

> **目的：用空转延时把"显示一次"变成"持续刷新"，并演示"循环起点放在 push 之后"这一栈平衡技巧。** 它是 `t2b`（可按键退出）的直接前身。
