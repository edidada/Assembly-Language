# 这段代码的目的：实验 16——装一个 `int 7ch`，用功能号分发到 4 个子程序（清屏 / 前景色 / 背景色 / 上滚）

## 一、接口

```
int 7ch：ah = 功能号，al = 颜色值（仅功能 1、2 用）
  0 清屏    1 设前景色    2 设背景色    3 向上滚动一行
```

## 二、`org 200h` 是这份代码的关键

```asm
    mov cx,offset lpend - offset lp
    ...
    org 200h
lp: ...
```

`org 200h` 把后面的代码按"从偏移 200H 开始"来汇编。于是 `offset lp = 200H`、`table` 里 `dw sub1` 之类也都是 `200H + 实际偏移`。

为什么要这样？因为例程最终在 `0000:0200` 执行，`cs = 0`。只有把所有标号的偏移都按 `200H` 起算，例程里的 `call word ptr table[bx]` 才能算出正确地址——**否则搬过去之后所有内部跳转都会指错地方**。

## 三、功能分发

```asm
setscreen:
    jmp short set
    table dw sub1,sub2,sub3,sub4
set:
    push bx
    cmp ah,3
    ja sret              ; 功能号 > 3 直接返回
    mov bl,ah
    mov bh,0
    add bx,bx
    call word ptr table[bx]
sret:
    pop bx
    iret
```

- `ja` 而不是 `jg`：功能号是无符号的，`ah = FFH` 时要被判成"超范围"，用 `jg` 会当成 -1 放过去。
- `call word ptr table[bx]` 是**段内间接调用**：只换 `IP`，`CS` 不变（仍是 0）。

## 四、四个功能

| 功能 | 做法 | 关键点 |
| --- | --- | --- |
| 0 清屏 | 2000 个字符位写空格 | 只写偶数字节，属性保留 |
| 1 前景色 | `and 11111000b` 清低 3 位，`or al` 设新色 | `al` 是调用者给的颜色 |
| 2 背景色 | `shl al,4` 移到高 4 位，`and 10001111b` 清背景位 | 注意 `10001111b` 还保留了闪烁位 |
| 3 上滚 | 24 行 × 160 字节 `rep movsb`，末行填空格 | `ds`、`es` 都设成 `0B800H`，段内搬移 |

上滚的实现要点：

```asm
mov si,160     ; 源：第 2 行
mov di,0       ; 目的：第 1 行
mov cx,24
sub4s: push cx
       mov cx,160
       rep movsb
       pop cx
       loop sub4s
```

内层要用 `cx` 做 `rep` 的计数，所以先 `push cx` 存外层行数——和 `ch7` 的多重循环是同一个套路。`rep movsb` 执行完 `si`、`di` 已经各前进 160，下一行直接继续。

## 五、这份源码的小笔误

`sub2` 里的注释错位：

```asm
                                            ; 恢复 es
    pop es                                  ; 恢复 cx
    pop cx                                  ; 恢复 bx
    pop bx                                  ; 返回分发程序
```

注释整体上移了一行，指令本身是对的（`push bx/cx/es` → `pop es/cx/bx`）。

## 六、怎么验证

```
lab16.exe     ; 安装，退出
lab16d.exe    ; 清屏
lab16a.exe    ; 前景色 = 2（绿）
lab16b.exe    ; 背景色 = 3
lab16c.exe    ; 上滚一行
```

四个测试程序都是单独的小 exe，必须在**同一次 DOSBox 会话**里按顺序运行。

## 七、目的总结

> **目的：用"功能号 + 偏移表 + 段内间接 call"实现一个多功能的软件中断，并用 `org 200h` 解决"代码搬家后偏移错位"的问题。** 它是第 16 章的集大成实验，把定址表、`iret`、显存操作、`rep movsb` 全串了起来。
