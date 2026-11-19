# 双异步 FIFO 在线背压诊断版

本版在 A、B 读域各增加一个独立诊断模块。课程报告、字段表和场景追踪见 [创新报告](INNOVATION_REPORT.md) 和 [验收矩阵](UPDATED_REQUIREMENTS_TRACEABILITY.md)。本轮证据在 `results/stage2/`。目录外的历史日志和基础版文档对应 v1.0。

## 从解压目录复现

在项目根目录运行 Bash，安装 Python 3.9+、Icarus Verilog（含 vvp）及 Yosys。源码压缩包内置基础标签导出的四个 RTL 文件，比较脚本仅为同时编译的基础模块更名。源码版本从 Git 或压缩包提交标识读取，实际 RTL 始终按文件计算 SHA-256。

```bash
python3 scripts/diagnostics.py                         # D1–D9、参数拒绝和故障注入
python3 scripts/regress.py --waves build/waves          # 原输入矩阵 + 诊断逐拍检查
python3 scripts/diagnostics.py --compare --out build/compare-directed
python3 scripts/regress.py --compare --out build/compare-random  # D10、两版同拍比较
bash scripts/ppa_pair.sh                                # 基础/创新 × 2/3 级通用综合
```

一键运行以上步骤可用 `bash scripts/stage2.sh`。若要复现报告中的单元映射、STA 与活动率功耗估算，先设置以下环境变量。两个版本使用相同的工具与脚本，新增输出沿用所属读域的 I/O 延迟和负载。综合输出在 `build/ppa-pair/{base,innovation}/`，原始网表位于日志中记录的临时目录。

```bash
export FIFO_LIB=/absolute/path/to/NangateOpenCellLibrary_typical.lib
export FIFO_STA=/absolute/path/to/sta
bash scripts/ppa_pair.sh
```

波形用 `gzip -dc results/stage2/diag/w16_t16.vcd.gz > diag.vcd` 解压，在 GTKWave 打开 `tb_diag` 的 `rclk`、`r_req`、`r_ready`、`r_backpressure` 和两路 `dut.channel[*].diagnostic`。D3 的第 16 个有效沿同时更新三个首次告警字段。

## 基础版运行资料（历史）


两个 32 bit × 256 通道，Verilog-2001 RTL，SystemVerilog 自检平台。A 的读写时钟频率比为 5∶3，B 为 7∶2，设计接受独立时钟。接口、边沿、复位行为和监控位段见 [ARCHITECTURE.md](docs/ARCHITECTURE.md)。

## 运行

在项目根目录使用 Linux/WSL Bash。需要 Python 3（3.9 或更新）、Git、Icarus Verilog 和 vvp。综合另外需要 Yosys。映射分析需要兼容的 Liberty 库及 OpenSTA。记录的工具版本见各结果目录内的 JSON。

```bash
python3 scripts/regress.py --waves build/waves
python3 scripts/synth.py
```

第一条从当前源码新编译全部配置，执行六个场景、多种子、同沿／近沿／错相、三级同步、极端频率比、替代阈值、长压测和两个负对照。成功时打印 `ACCEPTANCE PASS cases=8`，日志在 `build/regression/`，波形在 `build/waves/`。复现单一场景矩阵条目可用 `python3 scripts/regress.py --case nominal_near --out build/replay`。

提交的技术映射和 STA 用 Nangate45 typical Liberty、Yosys 0.33 和 OpenSTA 2.0.17。Nangate45 的输出负载是 5 fF。可以从 OpenROAD Flow Scripts 的 Nangate45 平台取得该 Liberty，复跑前将 SHA-256 与提交结果核对。[Nangate45 Liberty](https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts/blob/master/flow/platforms/nangate45/lib/NangateOpenCellLibrary_typical.lib)

如果系统没有 `sta`，Ubuntu amd64 可把归档软件包解压到本地目录后使用其中的 `usr/bin/sta`。本轮所用包为 `opensta_0~20191111gitc018cb2+dfsg-1.1_amd64.deb`，SHA-256 为 `9ec29cc74cc66cd82e6fa85aad2d3897c6315aa26adbc380892416e7a5e87a1b`。[Ubuntu 软件包归档](https://archive.ubuntu.com/ubuntu/pool/universe/o/opensta/)

```bash
sha256sum /path/to/NangateOpenCellLibrary_typical.lib
# Expected: 8d540a4d4cf6d09d27c87ad067857a9c0c2eeb023ab7a56e058cd3113db4e9b1
python3 scripts/synth.py --lib /path/to/NangateOpenCellLibrary_typical.lib \
  --sta sta --abc-constraints constraints/nangate.abc --nangate-reset-buffers
```

脚本保留 Yosys 会话、OpenSTA 报告和 CDC 目标约束。用 `gunzip -c waves/nominal_coincident.vcd.gz > build/nominal.vcd` 解出提交波形后，可用 GTKWave 查看。本地重新生成的波形内容和提交证据均对应脚本日志，VCD 首行日期可能因运行时间不同而变化。

## 目录

| 路径 | 内容 |
|---|---|
| `rtl/` | 通道核心、CDC/复位、RAM、双通道顶层和监控 |
| `tb/` | 双通道场景编排、独立读写驱动、参考队列、检查器与覆盖率 |
| `scripts/`、`constraints/` | 回归、综合、时序、固定工作点与 CDC 约束 |
| `results/`、`waves/` | 冻结时的真实日志、汇总与 VCD |
| `docs/` | 需求矩阵、架构、验证与 PPA 报告 |

原始 ZIP 位于 Git 的 `original-baseline` 分支提交 `cf05527`，SHA-256 为 `D19A3C0D99ECFB52024D661972FEFF95CB2D51A52889FB723403F0B84054B60B`。基础开发位于 `fifo-base` 分支。课程原文件和旧报告仍在初始归档中。

冻结标签为 `fifo-base-v1.0`。验证和 PPA 使用的源码提交及文件哈希见 [干净克隆验收日志](results/acceptance_audit.log)、[仿真汇总](results/verification/summary.json) 和 [PPA 汇总](results/ppa/summary.json)。用 `sha256sum -c results/SHA256SUMS` 可校验结果和 VCD 文件。

## 独立复核随机波形

```bash
python3 scripts/regress.py --compare --case nominal_coincident --out build/burst-wave --waves build/burst-wave
python3 scripts/burst_coverage.py build/burst-wave
```

最终交付可在根目录用 `sha256sum -c results/stage2/SHA256SUMS` 检查本阶段源码、文档、日志与压缩波形。各次运行的提交号与源文件哈希见对应的 summary.json。
