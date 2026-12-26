# RV32I · 五级流水线处理器

> **早期课程项目 · 2025 年 11 月**
>
> 最后一次原始 RTL 修改是 **2025-11-20**，原 README 最后修改于 **2025-11-22**。当时没有使用 Git，日期来自本地文件的最后修改时间（北京时间）。**2026-12-26** 整理公开时补充了寄存器检查，修复了下文记录的写回旁路问题。

这是我在 2025 年 11 月 19 日到 20 日写的 Verilog 练习。目标是把一段汇编程序送进流水线，沿着波形看清一条指令何时得到操作数、何时写回，以及下一条指令需要等多久。

## 运行仿真

需要 Icarus Verilog 和 `vvp`。仓库已经带了 [40 个指令字](tb/test.hex)，可以直接运行。

在项目根目录用 Linux 或 WSL 执行

```sh
iverilog -g2012 -Irtl -s tb_riscv_core -o core.vvp rtl/*.v tb/*.v
vvp core.vvp +wave
```

Windows PowerShell 也可以运行 `./tb/sim.ps1 -Wave`。省略 `+wave` 或 `-Wave` 就不会写出波形文件。修改 [test.asm](tb/test.asm) 后，可使用 RISC-V 裸机 GCC 工具链运行 `./tb/compile.ps1` 更新指令镜像。

预期输出

```text
PASS: signature 0xCAFE and 21 register checks
```

## 一次误报的通过

整理公开时，我重新检查了旧仿真。程序先计算 `x4 = 10 + 20`，把它存入内存，再读回到 `x13`。原测试用 `beq x4, x13` 判断是否成功。两个寄存器里同样是错误的 20，分支仍然成立，最后内存地址 `0x100` 也照常写入了成功标记 `0xCAFE`。

问题发生在一条指令写回、另一条指令同时译码的那个时钟沿。译码级锁存了旧值，而执行级的转发已经来不及补救。公开版在[寄存器堆](rtl/reg_file.v)的两个读端口加了写回旁路，并在[测试平台](tb/tb_riscv_core.v)里单独核对 21 个寄存器。原版有 5 处不符。

| 寄存器 | 汇编中的用途 | 原版 | 加入旁路后 |
| --- | --- | ---: | ---: |
| x4 | 加法 | 20 | 30 |
| x5 | 减法 | -10 | 10 |
| x13 | 读回存储结果 | 20 | 30 |
| x22 | 紧邻使用指令的加载 | 20 | 30 |
| x23 | 使用刚加载的值加 10 | 30 | 40 |

## 沿着流水线读代码

```mermaid
flowchart LR
    IF[IF 取指] --> ID[ID 译码] --> EX[EX 执行] --> MEM[MEM 访存] --> WB[WB 写回]
    MEM -. 转发 .-> EX
    WB -. 转发 .-> EX
    WB -. 同周期旁路 .-> ID
```

从 [顶层](rtl/riscv_core_top.v) 进入 [数据通路](rtl/datapath.v)，再看 [冒险处理](rtl/hazard_unit.v)。用 GTKWave 打开 `riscv_core.vcd`，观察 `stall_if`、`flush_id` 和 `flush_ex` 如何响应加载依赖与分支跳转。

这是一份学习记录。测试覆盖随附的汇编程序，尚未进行完整的 RISC-V 指令集兼容性验证，也没有板级性能结论。
