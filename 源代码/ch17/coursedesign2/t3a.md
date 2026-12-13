# 这段代码的目的：课程设计 2 的第四步——输入 12 位数字，写回 CMOS，再显示出来

## 一、流程

```
start → set_clock（读 12 位输入 → 写 CMOS） → clock（读 CMOS → 显示）
```

输入格式 `YYMMDDHHMMSS`，全部是数字，共 12 个。

## 二、`set_clock` 的核心：**倒着取**

```asm
call getstr            ; 输入压进字符栈，最后压入的是回车前的 0
mov di,5               ; 从 unit_num[5] 开始，即单元号 0（秒）
mov ah,1
call charstack         ; 先弹掉结束符 0
setclock_in:
    mov ah,1
    call charstack     ; 弹出一个字符 → al（个位）
    sub al,30h
    mov bl,al
    mov ah,1
    call charstack     ; 再弹一个 → al（十位）
    sub al,30h
    shl al,1 ×4        ; 十位左移 4 位
    or  bl,al
    mov al,unit_num[di]
    out 70h,al         ; 选单元
    mov al,bl
    out 71h,al         ; 写 BCD
    cmp di,0
    je  setclock_ret
    dec di
    jmp setclock_in
```

栈是后进先出，所以**最后输入的"秒个位"最先弹出**，正好对应从 `unit_num[5]`（秒）倒着写到 `unit_num[0]`（年）。`di` 从 5 递减到 0，单元号表 `9,8,7,4,2,0` 正好被倒着消费一遍。

`shl al,1` 连做四次就是左移 4 位；等价于 `mov cl,4 / shl al,cl`，但这里 `cl` 已被别处占用，作者选了最笨也最安全的写法。

## 三、写 CMOS 必须注意的三件事

| 事项 | 本例 | 正确做法 |
| --- | --- | --- |
| RTC 更新周期 | 直接 `out 71h` | 先读单元 `0AH` 的 `UIP` 位，等它为 0 再写，否则写入可能被丢弃 |
| BCD / 二进制模式 | 假定是 BCD | 单元 `0BH` 的 bit2 决定格式，二进制模式下写 BCD 会得到错误时间 |
| 位数校验 | 不检查输了几位 | 输入不足 12 位时 `charpop` 在空栈上返回**未改变的 `al`**，会把垃圾写进 CMOS |

第三条最危险：`charstack` 的 `charpop` 在 `top == 0` 时直接 `jmp sret`，`al` 保持上一次的值，于是同一个数字被写进多个单元，时间直接乱掉。

## 四、`clock` 里的段切换

```asm
clock_in:
    mov ax,cs
    mov ds,ax        ; 字符串模板和数据表都在代码段
    ...
    pop ds           ; 返回前恢复
```

所以 `clock` 内部 `ds = cs`，`format[bx]` 和 `unit_num[si]` 都能直接访问；而 `set_clock` 用的是 `ds = data`（`start` 设的），靠 `assume` 自动补的 `cs:` 前缀去取 `unit_num`。

## 五、怎么验证

```
t3a.exe
; 输入 2612132230 这样 12 位数字，回车 → 屏幕显示刚写入的时间
```

改完之后用 DOSBox 的 `date` / `time` 命令复核。若时间没变，多半是位数不够或 ROM 里的 CMOS 被模拟器锁住。

## 六、目的总结

> **目的：把"输入—转换—写硬件"串起来，用栈的 LIFO 特性天然实现"从最低位开始写"。** 它是 `task` 里功能 4 的原型，也集中暴露了直接操作 RTC 的三个风险点。
