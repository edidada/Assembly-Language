# 这段代码的目的：课程设计 2 的完整程序——菜单 + 四个功能（重启 / 引导系统 / 时钟 / 改时钟）

## 一、总体结构

```
start（显示菜单）→ int 16h 等按键 → setscreen（按数字分发）→ 回到 start
```

四个功能通过 `table` 里的偏移表分发，`al - 30H` 把 ASCII 数字变成下标：

```asm
table dw 0,reset_pc,start_system,clock,set_clock   ; 0 号位空着，让下标和按键数字对齐
...
sub al,30h
cmp al,4
ja setret
mov bl,al
mov bh,0
add bx,bx
call word ptr table[bx]
```

**预留 0 号位**是个很实用的技巧：不用 `dec al`，下标天然等于按键上的数字。

## 二、四个功能各自怎么实现

| 功能 | 关键手法 | 说明 |
| --- | --- | --- |
| 1 重启 PC | `push 0FFFFH` + `push 0` + `retf` | `retf` 把 `CS:IP` 置成 `FFFF:0000`，即物理地址 `0FFFF0H`，BIOS 复位入口 |
| 2 引导系统 | `int 13h` 读 C 盘 0 面 0 道 1 扇区到 `0:7C00`，再 `retf` 跳过去 | 等价于"手工执行 BIOS 的引导流程" |
| 3 时钟 | 读 CMOS → 填模板 → `show_str`，`ESC` 退出、`F1` 换色 | 与 `t2b` 相同，但修掉了那个 `inc` 破坏 `ZF` 的 bug |
| 4 改时钟 | `getstr` 输入 12 位 → 倒序写 CMOS | 与 `t3a` 的 `set_clock` 相同 |

`reset_pc` 的 `push/push/retf` 比 `jmp far ptr` 更省字节，也是"用栈构造一次远跳转"的经典写法。

## 三、`clock` 里修掉的那个 bug

`t2b` 是：

```asm
cmp ah,3bH
inc word ptr [bp+4]     ; 先改，破坏了 ZF
jne clock_ini
```

`task` 改成：

```asm
cmp ah,3bH
jne short clock_ini     ; 先判断
inc word ptr [bp+4]     ; 再改
and word ptr [bp+4],07H ; 并把颜色规范到 0~7
jmp short clock_ini
```

顺序对了，还多了一条 `and ...,07H`：`inc` 会让颜色值一路涨到 `0FFH`，加上掩码后只在 0~7 之间循环，不会把背景色/闪烁位改乱。

## 四、几个要注意的地方

| 问题 | 说明 |
| --- | --- |
| 没有"退出"菜单项 | 主循环 `jmp start` 永不结束，只能重启 DOSBox |
| `start_system` 不检查 `int 13h` 的返回值 | C 盘不存在时 `CF=1`，但仍会跳 `0:7C00` 执行垃圾 |
| `clock` 的初始颜色仍是随机值 | `mov cx,[bp+4]` 取的是自己 `push cx` 的副本，第一次显示的颜色不确定（`F1` 之后才被规范） |
| `main` 菜单用 `ds = cs` | `menu` 里切了 `ds`，返回前 `pop ds` 恢复，否则后面的 `charstack` 会用错段 |

## 五、怎么验证

```
task.exe
; 菜单出现 → 按 3 看时钟（ESC 返回）→ 按 4 改时间 → 按 1 重启 / 按 2 引导
```

`1`、`2` 有破坏性（重启 / 引导），建议在 DOSBox 里先只测 `3`、`4`。

## 六、目的总结

> **目的：把前面所有零件（菜单、显示、字符栈、CMOS、磁盘中断）拼成一个可交互的"伪操作系统界面"。** 它是全书课程设计的正式答案，`tasksr` 则是它的"装到软盘上自己引导"版本。
