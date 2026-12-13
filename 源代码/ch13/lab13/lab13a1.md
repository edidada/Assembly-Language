# 这段代码的目的：实验 13(1) 的安装程序——把 `show_str` 装成 `int 7ch`

## 一、安装流程（和 `lab12` 一模一样）

```asm
mov word ptr es:[7ch*4],200h     ; 7CH 号向量 → 0000:0200
mov word ptr es:[7ch*4+2],0
...
mov cx,offset lpend - offset lp
cld
rep movsb                        ; 例程搬到 0000:0200
mov ax,4c00h
int 21h
```

装完就退出，向量表留在内存里，供 `lab13a2.exe` 调用。

## 二、例程接口

```
int 7ch：dh = 行号，dl = 列号，cl = 颜色，ds:si = 以 0 结尾的字符串
```

和 `ch10` 的 `show_str` 参数完全一致，只是调用方式从 `call` 变成了 `int`——**多了一层 `iret`，少了一次 `call`**。

## 三、偏移计算

```asm
mov ah,0
mov al,160
mul dh          ; ax = 160 × 行
add di,ax
mov al,2
mul dl          ; ax = 2 × 列（上一次的 ax 已被 add 走）
add di,ax
```

第一次 `mul` 之后必须先把 `ax` 加进 `di`，再做第二次乘法——`mul` 会覆盖 `ax`，顺序反了就丢掉行偏移。

## 四、这个实现的两个缺陷

| 缺陷 | 后果 |
| --- | --- |
| 只 `push ax / es / di`，**没有保护 `si`** | 返回后调用者的 `si` 已指向字符串末尾，若调用者还要用 `si` 就会错 |
| 没有保护 `cx`、`dx` | 本例中 `cx` 只读（`cl` 当颜色）、`dx` 只读，暂时无害；但按规范应全保存 |

`iret` 只恢复 `ip/cs/flags`，**不会**恢复任何通用寄存器，所以子程序里改过的寄存器必须自己 `push`/`pop`。

## 五、怎么验证

```
lab13a1.exe        ; 安装，退出
lab13a2.exe        ; 在同一 DOSBox 会话里运行，屏幕第 11 行第 11 列出现绿色 welcome to masm!
```

用 `debug` 可以看完安装后 `d 0:1F0`（`7CH*4 = 1F0H`）确认向量已改成 `00 02 00 00`。

## 六、目的总结

> **目的：把已有的显示子程序"升格"成中断例程，体验 `call/ret` 与 `int/iret` 的等价与差异。** 与 `lab13a2` 配对使用，是第 13 章"用中断例程写子程序"的第一个完整例子。
