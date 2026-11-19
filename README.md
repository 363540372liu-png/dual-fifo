# 双异步 FIFO · 课程设计正式冻结版 v2.1

标签 `fifo-final-v2.1` 指向正式交付提交，包含本轮测试、四组综合与时序报告。验证源码提交为 `d303ba6d12d0ffe0cf3df529b4f6825a482412f6`。ZIP 中的 `ARCHIVE_REVISION` 记录交付提交全号。Git 工程可用 `git rev-parse 'fifo-final-v2.1^{}'` 查看。

- [最终验证报告](FINAL_VERIFICATION_REPORT.md) 涵盖 6.1–6.6、D1–D11、两版逐拍对照与负例。
- [最终创新报告](FINAL_INNOVATION_REPORT.md) 给出 D11 交换两路的实测对照。
- [最终 PPA 报告](FINAL_PPA_REPORT.md) 列出四组资源、四个端点逐项映射和诊断路径。
- [需求追踪](FINAL_REQUIREMENTS_TRACEABILITY.md) 与 [发布记录](RELEASE_NOTES.md) 对应本轮交付。
- `results/final/` 保存本轮证据。其他结果目录、未带 FINAL 前缀的早期技术报告及阶段校验清单属于历史版本，可在各自标签检验。

## 从干净源码运行

在解压后的项目根目录使用 Linux/WSL Bash，准备 Python 3.9+、Icarus Verilog 与 vvp 12.0、GNU coreutils。对照使用包内 `reference/fifo-base-v1.0-rtl.tar.gz` 的真实源码，可直接在无 Git 仓库的目录中运行。

```bash
sha256sum --quiet -c FINAL_SOURCE_SHA256SUMS
sha256sum --quiet -c FINAL_DELIVERY_SHA256SUMS
bash scripts/final_run.sh verification
```

上式在 `build/final/` 写入定向测试、完整原激励矩阵、D11 双版本同激励实验与随机同激励矩阵，并对随机名义波形再统计。若只复现 D11 及其定向配套用例，可执行下式。D11_BASE 与 D11_DUT 为两套实际寄存器读数，GTKWave 可查看两轮有效阻塞及告警沿。

```bash
python3 scripts/diagnostics.py --compare --out build/d11
grep '^D11' build/d11/w16_t16.log
gzip -dc build/d11/w16_t16.vcd.gz > build/d11/compare.vcd
```

## 四组 PPA 与一键复现

准备 Yosys 0.33（含 ABC）、OpenSTA 2.0.17 和 Nangate45 typical Liberty；库 SHA-256 应为 `8d540a4d4cf6d09d27c87ad067857a9c0c2eeb023ab7a56e058cd3113db4e9b1`。[OpenROAD Nangate45 工艺库](https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts/blob/master/flow/platforms/nangate45/lib/NangateOpenCellLibrary_typical.lib)

```bash
export FIFO_LIB=/absolute/path/to/NangateOpenCellLibrary_typical.lib
export FIFO_STA=/absolute/path/to/sta
bash scripts/final_run.sh ppa
# 从头运行仿真、对照与四组 PPA
bash scripts/final_run.sh all
```

PPA 入口临时保存映射网表，综合 .ys 文件记录实际路径。四组原始报告均包含四个复位端点映射，创新版报告的 DIAG 小节包含八类指定起终点的路径。附加的全部诊断 D 端查询及复跑办法见最终 PPA 报告。若使用旧版 OpenSTA，TMPDIR 宜选不含空格的 ASCII 路径。
