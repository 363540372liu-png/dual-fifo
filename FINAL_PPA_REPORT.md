# v2.1 最终综合与静态时序

四组结果取自本轮重新编译的门级网表。Yosys 0.33、ABC、OpenSTA 2.0.17，Nangate45 typical（1.10 V、25 ℃）。四时钟 A 写/读 10/6 ns、B 写/读 14/4 ns；本域输入预算最大/最小 0.40/0.05 ns，输出 0.40/0 ns，负载 5 fF，setup/hold 不确定度 0.10/0.02 ns。两版均推断两份 32×256 存储器，并按相同脚本展开成标准单元。功耗单位 mW，分别采用输入活动率 0.10、0.30 和占空比 0.50。[实际命令](results/final/ppa-run.log) · [SDC](constraints/nominal.sdc)

|版本/同步级数|控制 FF|映射 FF（含 RAM）|组合单元|库面积 µm²|最差 setup/hold ns|功耗估算 0.10/0.30 mW|
|---|---:|---:|---:|---:|---:|---:|
|[base/s2](results/final/ppa/base/s2_sta.log)|614|16994|45394|143718.470|+0.9581 / +0.0610|22.42543 / 22.85558|
|[base/s3](results/final/ppa/base/s3_sta.log)|650|17030|45404|143918.768|+0.9205 / +0.0610|22.48281 / 22.91252|
|[innovation/s2](results/final/ppa/innovation/s2_sta.log)|762|17142|45782|145011.230|+0.9101 / +0.0610|23.10198 / 23.53736|
|[innovation/s3](results/final/ppa/innovation/s3_sta.log)|798|17178|45794|145214.188|+0.9032 / +0.0610|23.16563 / 23.59997|

顶层资源、最差裕量及两种活动率功耗与 v2.0 对应配置逐项相同。此次新增报告查询，通过网表连接定位路径，没有改变映射、时序预算或寄存器。两级集成面积增量 1292.760 µm²（0.900%），控制 FF 增加 148；三级面积增量 1295.420 µm²。两级顶层最差 setup 裕量相对基础版减少 0.0480 ns，三级减少 0.0173 ns。顶层 setup 最差仍是 B 读域半周期释放路径。每份诊断模块单独映射的面积见 [独立面积日志](results/final/ppa/diag_area.log)。

## 四个未约束端点逐项对账

每个版本都有四个本域复位同步链首级。下表从各组映射 JSON 的 Q 驱动反查实例，程序断言 D 接常数 1、CK 接指定端口且首级 Q 接次级 D，再将实例集合与 OpenSTA 的四条警告逐一核对。起点为常量，没有数据发射时钟或可变化的数据路径可计算 setup/hold。arst_n 接异步复位引脚，未配置同步输入延迟。首级释放仍有异步复位撤销风险，由复位同步链处理；功能数据路径没有使用此例外。表中最后一列是下一段真实级间路径的接收引脚。

|原始 STA|域|起点 → 未约束终点|RTL 寄存器|首级 Q 后接|
|---|---|---|---|---|
|[base/s2](results/final/ppa/base/s2_sta.log)|r0|常数 1 → mapped_110903/D|channel[0].fifo.r_reset.release_pipe[0]|mapped_110904/D|
|[base/s2](results/final/ppa/base/s2_sta.log)|w0|常数 1 → mapped_110906/D|channel[0].fifo.w_reset.release_pipe[0]|mapped_110907/D|
|[base/s2](results/final/ppa/base/s2_sta.log)|r1|常数 1 → mapped_109734/D|channel[1].fifo.r_reset.release_pipe[0]|mapped_109735/D|
|[base/s2](results/final/ppa/base/s2_sta.log)|w1|常数 1 → mapped_109769/D|channel[1].fifo.w_reset.release_pipe[0]|mapped_109770/D|
|[base/s3](results/final/ppa/base/s3_sta.log)|r0|常数 1 → mapped_111414/D|channel[0].fifo.r_reset.release_pipe[0]|mapped_111415/D|
|[base/s3](results/final/ppa/base/s3_sta.log)|w0|常数 1 → mapped_111417/D|channel[0].fifo.w_reset.release_pipe[0]|mapped_111418/D|
|[base/s3](results/final/ppa/base/s3_sta.log)|r1|常数 1 → mapped_110163/D|channel[1].fifo.r_reset.release_pipe[0]|mapped_110164/D|
|[base/s3](results/final/ppa/base/s3_sta.log)|w1|常数 1 → mapped_110166/D|channel[1].fifo.w_reset.release_pipe[0]|mapped_110167/D|
|[innovation/s2](results/final/ppa/innovation/s2_sta.log)|r0|常数 1 → mapped_113133/D|channel[0].fifo.r_reset.release_pipe[0]|mapped_113134/D|
|[innovation/s2](results/final/ppa/innovation/s2_sta.log)|w0|常数 1 → mapped_113168/D|channel[0].fifo.w_reset.release_pipe[0]|mapped_113169/D|
|[innovation/s2](results/final/ppa/innovation/s2_sta.log)|r1|常数 1 → mapped_111698/D|channel[1].fifo.r_reset.release_pipe[0]|mapped_111699/D|
|[innovation/s2](results/final/ppa/innovation/s2_sta.log)|w1|常数 1 → mapped_111733/D|channel[1].fifo.w_reset.release_pipe[0]|mapped_111734/D|
|[innovation/s3](results/final/ppa/innovation/s3_sta.log)|r0|常数 1 → mapped_113612/D|channel[0].fifo.r_reset.release_pipe[0]|mapped_113613/D|
|[innovation/s3](results/final/ppa/innovation/s3_sta.log)|w0|常数 1 → mapped_113647/D|channel[0].fifo.w_reset.release_pipe[0]|mapped_113648/D|
|[innovation/s3](results/final/ppa/innovation/s3_sta.log)|r1|常数 1 → mapped_112095/D|channel[1].fifo.r_reset.release_pipe[0]|mapped_112096/D|
|[innovation/s3](results/final/ppa/innovation/s3_sta.log)|w1|常数 1 → mapped_112098/D|channel[1].fifo.w_reset.release_pipe[0]|mapped_112099/D|

保留这四条诊断，无新增 false path。常数 D 的警告不会漏掉普通时钟数据路径，也不构成对外部异步复位 recovery/removal 的保证；本域释放传播继续参与分析。Gray 源至异步首级按通道分别使用 5.8/3.8 ns 最大延迟，异步钟间的 hold 例外与同域同步器级间分别处理。STA 原始报告中列出了每组发射、捕获位及首两级间的检查。诊断输出按自己的读时钟施加延迟及负载。当前结果采用理想时钟、布线前延迟模型，缺少绕线寄生、实际位间偏斜、工艺角扫描和硅上 MTBF；这些物理量需布局布线及器件参数验证。

## 诊断路径

每行在指定源寄存器组与接收寄存器组之间查询该域最差 setup。通过映射网表的 Q 驱动定位单元名称；首次现场分别报告数据输入与段长触发的使能选择路径。延迟按读时钟上升沿至目的 D 的到达时间统计，包含源触发器 clock-to-Q；组合级数为其间经过的组合单元数。对同域上升沿路径发射时刻为 0 ns。实际库单元类型、管脚、增量延迟与 required time 均在对应日志的 DIAG 小节。

|原始 STA|域|源字段 → 目的字段|实际发射 → 接收实例|组合级数|到达 ns|setup 裕量 ns|
|---|---|---|---|---:|---:|---:|
|[innovation/s2](results/final/ppa/innovation/s2_sta.log)|r0|stall_len → stall_len|mapped_112152 → mapped_112155|10|0.6022|+5.2549|
|[innovation/s2](results/final/ppa/innovation/s2_sta.log)|r0|stall_len → stall_max|mapped_112152 → mapped_112140|18|1.0805|+4.7786|
|[innovation/s2](results/final/ppa/innovation/s2_sta.log)|r0|stall_len → timeout_seen|mapped_112152 → mapped_112135|5|0.4412|+5.4251|
|[innovation/s2](results/final/ppa/innovation/s2_sta.log)|r0|reads → first_timeout_rd_count|mapped_113350 → mapped_112103|1|0.1749|+5.6919|
|[innovation/s2](results/final/ppa/innovation/s2_sta.log)|r0|synced_wgray → first_timeout_occupancy|mapped_113103 → mapped_113390|17|1.0991|+4.7602|
|[innovation/s2](results/final/ppa/innovation/s2_sta.log)|r0|rbin → first_timeout_occupancy|mapped_113279 → mapped_113390|12|0.6455|+5.2219|
|[innovation/s2](results/final/ppa/innovation/s2_sta.log)|r0|stall_len → first_timeout_rd_count|mapped_112152 → mapped_112112|5|0.4717|+5.3874|
|[innovation/s2](results/final/ppa/innovation/s2_sta.log)|r0|stall_len → first_timeout_occupancy|mapped_112152 → mapped_113382|5|0.4717|+5.3874|
|[innovation/s2](results/final/ppa/innovation/s2_sta.log)|r1|stall_len → stall_len|mapped_110269 → mapped_110284|9|0.5808|+3.2774|
|[innovation/s2](results/final/ppa/innovation/s2_sta.log)|r1|stall_len → stall_max|mapped_110269 → mapped_110223|18|0.9526|+2.9065|
|[innovation/s2](results/final/ppa/innovation/s2_sta.log)|r1|stall_len → timeout_seen|mapped_110269 → mapped_110220|6|0.4888|+3.3785|
|[innovation/s2](results/final/ppa/innovation/s2_sta.log)|r1|reads → first_timeout_rd_count|mapped_111925 → mapped_110198|2|0.1943|+3.6648|
|[innovation/s2](results/final/ppa/innovation/s2_sta.log)|r1|synced_wgray → first_timeout_occupancy|mapped_111668 → mapped_111955|17|1.1130|+2.7463|
|[innovation/s2](results/final/ppa/innovation/s2_sta.log)|r1|rbin → first_timeout_occupancy|mapped_111844 → mapped_111955|12|0.6627|+3.1966|
|[innovation/s2](results/final/ppa/innovation/s2_sta.log)|r1|stall_len → first_timeout_rd_count|mapped_110269 → mapped_110197|6|0.5190|+3.3401|
|[innovation/s2](results/final/ppa/innovation/s2_sta.log)|r1|stall_len → first_timeout_occupancy|mapped_110269 → mapped_111947|6|0.5190|+3.3401|
|[innovation/s3](results/final/ppa/innovation/s3_sta.log)|r0|stall_len → stall_len|mapped_112517 → mapped_112520|10|0.6022|+5.2549|
|[innovation/s3](results/final/ppa/innovation/s3_sta.log)|r0|stall_len → stall_max|mapped_112517 → mapped_112505|18|1.0805|+4.7786|
|[innovation/s3](results/final/ppa/innovation/s3_sta.log)|r0|stall_len → timeout_seen|mapped_112517 → mapped_112500|5|0.4412|+5.4251|
|[innovation/s3](results/final/ppa/innovation/s3_sta.log)|r0|reads → first_timeout_rd_count|mapped_113837 → mapped_112476|1|0.1748|+5.6920|
|[innovation/s3](results/final/ppa/innovation/s3_sta.log)|r0|synced_wgray → first_timeout_occupancy|mapped_113532 → mapped_113869|17|1.0991|+4.7602|
|[innovation/s3](results/final/ppa/innovation/s3_sta.log)|r0|rbin → first_timeout_occupancy|mapped_113758 → mapped_113869|12|0.6578|+5.2096|
|[innovation/s3](results/final/ppa/innovation/s3_sta.log)|r0|stall_len → first_timeout_rd_count|mapped_112517 → mapped_112477|5|0.4717|+5.3874|
|[innovation/s3](results/final/ppa/innovation/s3_sta.log)|r0|stall_len → first_timeout_occupancy|mapped_112517 → mapped_113861|5|0.4717|+5.3874|
|[innovation/s3](results/final/ppa/innovation/s3_sta.log)|r1|stall_len → stall_len|mapped_110552 → mapped_110567|9|0.5808|+3.2774|
|[innovation/s3](results/final/ppa/innovation/s3_sta.log)|r1|stall_len → stall_max|mapped_110552 → mapped_110506|18|0.9526|+2.9065|
|[innovation/s3](results/final/ppa/innovation/s3_sta.log)|r1|stall_len → timeout_seen|mapped_110552 → mapped_110503|6|0.4888|+3.3785|
|[innovation/s3](results/final/ppa/innovation/s3_sta.log)|r1|reads → first_timeout_rd_count|mapped_112290 → mapped_110481|2|0.1943|+3.6648|
|[innovation/s3](results/final/ppa/innovation/s3_sta.log)|r1|synced_wgray → first_timeout_occupancy|mapped_112015 → mapped_112320|17|1.1130|+2.7463|
|[innovation/s3](results/final/ppa/innovation/s3_sta.log)|r1|rbin → first_timeout_occupancy|mapped_112209 → mapped_112320|12|0.6656|+3.1936|
|[innovation/s3](results/final/ppa/innovation/s3_sta.log)|r1|stall_len → first_timeout_rd_count|mapped_110552 → mapped_110480|6|0.5190|+3.3401|
|[innovation/s3](results/final/ppa/innovation/s3_sta.log)|r1|stall_len → first_timeout_occupancy|mapped_110552 → mapped_112312|6|0.5190|+3.3401|

s2 所查询诊断路径的最小裕量为 +2.7463 ns（r1，synced_wgray → first_timeout_occupancy，17 级，延迟 1.1130 ns）。

s3 所查询诊断路径的最小裕量为 +2.7463 ns（r1，synced_wgray → first_timeout_occupancy，17 级，延迟 1.1130 ns）。

### 将起点放宽到全部受约束输入

对每个读域的 74 个诊断寄存器 D 端执行不指定起点的查询后，最紧的是 B 域本地复位释放寄存器经有效状态控制到 stall_max 的半周期数据路径。两级为 mapped_111697 → mapped_110223，发射时刻 2.0000 ns、到达时刻 2.6775 ns，路径延迟 **0.6775 ns**，setup 裕量 **+1.1815 ns**。三级为 mapped_112094 → mapped_110506，路径延迟 **0.6845 ns**，裕量 **+1.1746 ns**。这一查询解释了为什么仅查看连续计数器加法路径会高估最紧裕量。[两级全起点报告](results/final/ppa/diagnostic/s2_all.log) · [三级全起点报告](results/final/ppa/diagnostic/s3_all.log)

复跑全起点查询时，在项目根目录设置 FIFO_LIB 为同一 Liberty、FIFO_NETLIST 为本次 ppa_pair 生成的相应创新顶层网表、FIFO_CDC 为同次相同级数的 cdc.tcl，执行 `sta -exit -no_init results/final/ppa/diagnostic/all_inputs.tcl`。临时网表目录可从综合 .ys 日志找到。
