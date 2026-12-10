# FreeBSD 15.1 构建与运行记录

- 日期：2026-12-10
- 测试机：FreeBSD 15.1-RELEASE amd64（VM111，4 vCPU / 8 GiB）
- 工具链：JWasm v2.20（本机源码构建）、dosbox 0.74
- 分支：`freebsd`（基于 `master`）

## 结论

66 个 DOS 汇编源全部用 JWasm 汇编成功，并在 DOSBox 中完成冒烟运行，验证了“汇编 → DOS 执行”的完整链路。

## 构建记录

在 FreeBSD 上构建 JWasm：

```sh
curl -fsSL -o /tmp/jwasm.tar.gz \
  https://github.com/Baron-von-Riedesel/JWasm/archive/refs/tags/v2.20.tar.gz
mkdir -p /tmp/jwasm-src && tar -xzf /tmp/jwasm.tar.gz -C /tmp/jwasm-src --strip-components=1
gmake -C /tmp/jwasm-src -f GccUnix.mak -j4
```

逐个汇编 `源代码/**/*.asm`：

```text
Assembly-Language jwasm OK=66 FAIL=0
```

## 运行记录

```sh
/tmp/jwasm-src/build/GccUnixR/jwasm -mz -Fo run/ci_smoke.exe 源代码/_ci/ci_smoke.asm
SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy \
  dosbox -c "mount c $(pwd)/run" -c "c:" -c "ci_smoke.exe" -c "exit"
```

结果：

```text
CI_OK.TXT: ASSEMBLY_CI_RUN_OK
```

## 说明

- 仓库同时归档了 65 个 DOS `.EXE`/`.OBJ` 产物；本轮只用源码重新汇编。
- 其余示例未逐个在 DOSBox 中运行，只运行了 CI 冒烟程序。