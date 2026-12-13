# 这段代码的目的：CI 冒烟测试——一个"能编译、能运行、能落盘"的最小 DOS 程序

## 一、它为什么存在

仓库的 GitHub Actions 需要证明两件事：

1. JWasm 能把 `.asm` 编成可运行的 MZ 程序；
2. DOSBox 能真的把它跑起来。

普通练习程序要么依赖显存、要么依赖键盘，在无头跑器上不好判定成败。这个程序只做**文件 I/O**，跑完会在 C 盘留下一个标记文件，CI 只要检查文件在不在，就知道"编译 + 运行"这条链通了。

## 二、流程

```asm
mov ah,3ch / lea dx,fname / int 21h   ; 创建 CI_OK.TXT，句柄在 ax
mov bx,ax                              ; 句柄存 bx
mov ah,40h / mov cx,mlen / lea dx,msg / int 21h   ; 写入标记
mov ah,3eh / int 21h                   ; 关闭
mov ax,4c00h / int 21h                 ; 返回码 0 退出
```

三个 DOS 功能号：`3CH` 创建、`40H` 写、`3EH` 关闭，是文件操作的"三板斧"。

## 三、`mlen equ $ - msg`

```asm
msg  db 'ASSEMBLY_CI_RUN_OK', 13, 10
mlen equ $ - msg
```

`$` 是当前偏移，`$ - msg` 就是字符串字节数（19 + 2 = 21）。用 `equ` 让"长度"跟着字符串自动变——改文案不用手改数字，这是汇编里最常用的自描述技巧。

## 四、`segment stack` 与 `dup (?)`

```asm
stack segment stack
    db 256 dup (?)
stack ends
```

- `stack` 参数让链接器把这个段写进 MZ 头的 `SS:SP`，程序一进来就有合法栈，不用手工 `mov ss`。
- `?` 是"未初始化"，不占文件体积（只在内存里分配），适合纯栈空间。

对比 `lab14`（没有栈段、`SS:SP = 0:0`）就能看出这个声明的价值。

## 五、CI 里怎么用它

```
cmake --build build --target asm__ci_ci_smoke
# 或本地：
jwasm -mz -Zm -q -Fo ci_smoke.exe 源代码/_ci/ci_smoke.asm
```

在 `dosbox-debug.yml` 里，`exe` 输入默认就是 `_ci/ci_smoke.exe`；`cmake/RunDosboxProgram.cmake` 会把 exe 所在目录挂成 C 盘、用 `> OUT.TXT` 抓屏幕输出，运行结束后把 `OUT.TXT` 和本次新生成的文件（包括 `CI_OK.TXT`）打印到日志里。

因为不碰显存和键盘，用 `SDL_VIDEODRIVER=dummy` 就能在 Ubuntu runner 上跑，不需要图形环境。

## 六、坑

| 坑 | 说明 |
| --- | --- |
| 文件名必须 ASCIZ | `3CH` 要 `0` 结尾的字符串，漏了 `,0` 会读到后面的字节 |
| 不检查 `CF` | 创建失败（如磁盘只读）时 `ax` 是错误码，被当句柄用会写失败，但程序仍然"正常退出" |
| 目录不能写 | DOSBox 里挂载的目录若只读，`CI_OK.TXT` 不会出现，CI 会误判成"运行失败" |

## 七、目的总结

> **目的：用最小的文件 I/O 程序给整条 CI 链路做探针——能汇编、能启动 DOSBox、能落盘、能正常退出。** 它是仓库工程化的一部分，不属于《汇编语言》正文，但和第 17 章"直接调 `int 21h`"的思路完全一致。
