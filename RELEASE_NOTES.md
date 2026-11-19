# fifo-final-v2.1 发布记录

|项目|记录|
|---|---|
|正式分支 / 标签|release/final-v2.1 / fifo-final-v2.1|
|被测源码提交|d303ba6d12d0ffe0cf3df529b4f6825a482412f6|
|交付提交|ZIP 内 ARCHIVE_REVISION，Git 中由标签解引用取得；交付提交在被测源码上加入报告与运行证据|
|保留的 v1.0 基线|fifo-base-v1.0，3a877c46b4f8ebf6cab01730de16c1e1d7400269|
|保留的 v2.0 基线|fifo-diag-v2.0，9ad8ada514d4dc117c2d960360c0367134203f52|
|源码清单 SHA-256|6d6512c511d51ad6c682db0b559c4e14032e2d9ceebeb1ea8a9dc174a51c4590|
|工具|Icarus/vvp 12.0、Yosys 0.33、ABC、OpenSTA 2.0.17、Nangate45 typical|

## 本轮差异

- tb_diag.sv 和 diagnostics.py 新增并要求 D11 成功标识。从基础寄存器与创新寄存器分别取值；每轮以顺序读完全部 64 字和空状态结束。
- tb_dual_fifo.sv 在双版本同激励条件下增加内部二进制和 Gray 指针对照。原有独立事务模型仍参与逐字、逐沿检查。
- synth.py 将实际映射单元与复位常量、域时钟、第二级 D 端核对，并提取诊断路径组；timing.tcl 追加指定起终点报告。名义时钟、负载、例外及 ABC 配置沿用原设定。
- final_run.sh 和源码校验清单构成正式复现入口。运行前检查源文件完整性；临时禁用诊断 checker 的负例已被该入口拒绝。
- 五份 RTL 文件与 v2.0 标签字节一致。此次加固集中在测试、端点定位、证据和报告。

## 验收结论与适用范围

在本报告的用例、参数与典型工艺约束范围内，未发现未解决的功能错误、未解释的 STA 端点或负裕量。第 6.4 项按本域登记防毛刺解释，阈值滞回宽度/滤波稳定拍数未由原题指定。首次现场的水位为本读域估计。功耗采用活动率模型，时序为布线前分析；实际布线偏斜、硅上 MTBF、芯片功耗及多角物理签核未执行。原始失败注入和预期失败均保留在 [正式运行目录](results/final/)。[最终验证](FINAL_VERIFICATION_REPORT.md) · [最终 STA](FINAL_PPA_REPORT.md)
