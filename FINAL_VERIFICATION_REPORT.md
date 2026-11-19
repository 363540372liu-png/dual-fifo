# v2.1 最终功能验证

实际测试源码提交为 `d303ba6d12d0ffe0cf3df529b4f6825a482412f6`。本轮从该提交导出干净源码，使用 Icarus Verilog / vvp 12.0 重新编译运行。每组命令、编译参数、种子和实际输出均在本轮目录中。默认时钟周期分别为 A 写/读 10/6 ns、B 写/读 14/4 ns。[正式执行日志](results/final/verification-run.log) · [源码清单](FINAL_SOURCE_SHA256SUMS)

## 基础验收与同激励对照

每种配置各运行两遍，第一遍使用原有流量，第二遍叠加随机阻塞突发并将 v1.0 冻结 RTL 和创新 RTL 同进程、同线驱动。两遍均检查 6.1–6.6、队列容量与顺序、回绕、复位和每域监控，要求每组 87/87 个指定功能 bin 命中（每路 40，双路联合状态 7）。这是功能覆盖口径。第二遍在每一对应时钟沿额外比较两版各通道二进制与 Gray 指针，以及 510 位原有接口。读写握手沿、数据和有序事务逐拍一致，对应吞吐与事务延迟一致。[原激励矩阵](results/final/regression/summary.json) · [同激励对照矩阵](results/final/random-lockstep/summary.json)

|配置|种子|级数|每路混合组数|输入条件|原激励 / 同激励对照|
|---|---:|---:|---:|---|---|
|nominal_coincident|17|2|6000|标称、同沿|PASS / PASS|
|nominal_near|101|2|6000|相差 1 ps|PASS / PASS|
|nominal_offset|2027|2|6000|错相|PASS / PASS|
|nominal_s3|17|3|6000|标称、同沿|PASS / PASS|
|extreme_s2|501|2|6000|两路分别 16:1 与 1:16|PASS / PASS|
|extreme_s3|501|3|6000|同上|PASS / PASS|
|stress_s3|737|3|30000|标称、错相|PASS / PASS|
|alternate_thresholds|991|2|6000|AF/AE = 200/24|PASS / PASS|

种子 17 的双版本随机混合窗口，A 两版都写 2441、读 2202、期末库存 239；B 两版都写 2631、读 2375、库存 256。独立满速窗口分别在 24.0048 µs 和 33.6048 µs 内读出 2400 字，首字可见延迟为 14 ns 和 10 ns。波形复算得到 A/B 最长阻塞 117/132 拍，并分别观测到高水位、低水位及双路同时阻塞。[原始事务与覆盖](results/final/random-lockstep/nominal_coincident.log) · [波形复算](results/final/random-lockstep/burst_coverage.json)

## 第 6.4 项边界及假设

组合比较器可因不同路径延迟在沿间产生瞬态变化。当前 RTL 对下一本域估计水位作比较，将结果登记为输出，AF 在 ≥224 时置位，AE 在 ≤32 时置位。默认相对满/空分别提前 32 字，水位以各域已同步的对端指针为准。连续有效沿真实往返穿越边界时允许逐拍切换。滞回需要额外退出阈值；稳定拍数滤波会等待若干拍再更新。任务书没有定义这两项参数，本次按“保持规定阈值提前量且输出无沿间跳变”解释去抖，此处为设计假设。

测试在两路分别三次往返 223↔224 和 32↔33，并进行连续填排；每本域沿核对标志和预测水位，等待同步延迟后再核对稳定值。还监视复位以外的沿间标志变化。替代阈值重新运行同一组测试。两种配置两路的阈值位图均为 1111。[默认 6.4 与 COVER](results/final/regression/nominal_coincident.log) · [替代阈值](results/final/regression/alternate_thresholds.log)

## 诊断场景

|用例|实际检查|结果|
|---|---|---|
|D1、D6|正常传输无阻塞；空读 70 次只记下溢|PASS|
|D2、D3|16×4 和 1×64，分别最大 4/64，单段第 16 拍现场为已读 3、水位 37|PASS|
|D4、D5|15/16/17 拍边界；二次更长阻塞更新峰值并保留首次现场|PASS|
|D7、D8|阻塞 700 拍、满写拒绝 18 次、顺序读回 256 字；交换两路长短负载|PASS|
|D9|4 位宽，阈值 1/15，20 拍后饱和为 15，复位重录；配置 0/16 按预期展开失败|PASS|
|D10|多种子、多相位、长短阻塞下逐沿校验整个诊断记录|PASS|
|D11|两个 4 段、32 拍的模式，两路并行并交换，锁存与恢复排空均检查|PASS|

D11 的每个并行场景各通道先写入 64 个可区分顺序的字，三次段间间隔各成功读取 1 个字。独立 checker 逐有效沿从 req、ready、empty 更新参考长度、峰值、段数和成功读数；首次现场水位取沿前可观察的读域水位，原 FIFO checker 另由事务与同步延迟核对该水位。参考值不依赖 DUT 的诊断输出。上升沿前采样、NBA 更新后 1 ps 比对，段长按有效读沿控制。长段第 16 拍锁存（3，61），接下来 10 个阻塞沿保持，解除后顺序读完 61 字并检查空标志与累计成功读数 64。四次实测见 [D11 双版本原始日志](results/final/d11-lockstep/w16_t16.log) 和 [关键 VCD](results/final/d11-lockstep/w16_t16.vcd.gz)。[D1–D9、D11 汇总](results/final/directed/summary.json)

## 失败检测与完整性

正式入口首先核对 RTL、TB、验证脚本、约束和基础源码归档的逐文件哈希。在临时副本删除诊断比较语句后，入口返回 1。仿真失败使用 $fatal；执行器检查子进程退出码及完成标识，180 秒超时退出，仿真平台另设 watchdog。每次重新编译 VVP 并清除旧汇总。三个负对照分别破坏字比较、空期末字保持和阈值触发时刻，均取得预期非零失败。诊断故障在参考段长 15、seen=0 时被捕获。正式套件只有观察到指定失败才接受这些负例。[禁用检查器实验](results/final/audit/disabled-checker.log) · [数据比较](results/final/regression/negative_compare.log) · [末字保持](results/final/regression/negative_hold.log) · [提前告警](results/final/d11-lockstep/negative.log)
