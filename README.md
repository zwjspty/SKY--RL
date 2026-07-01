# SKY--RL

本仓库是 `RL + Skyhook` 主线代码与汇报材料的精简版，面向主动隔振系统中的 Skyhook 控制复现、真实地面振动数据验证，以及 RL supervisor 调度框架验证。

## 项目主线

- 论文复现：基于论文传递函数与 Skyhook PID，复现固定增益 `K` 增大后振动指标下降的趋势。
- 工程诊断：分析 `full_filters / HPF / notch` 在简化模型中的稳定性问题，当前主线采用 `paper + lowpass`。
- 真实数据验证：使用 `Recording231.mat` 真实地面振动数据，比较固定 `K=50/60/70/75/85/90/100` 与 RL supervisor。
- 同链路评估：固定 K 与 RL supervisor 均通过 Simulink 链路评估，避免“同 K 不同实现口径”的问题。

## 当前结论

在真实地面振动数据下，固定中高增益 Skyhook 已经是很强的工程基线：

- `K=75`：振动退化较小，控制力显著降低。
- `K=85`：接近 `K=100` 的减振效果，同时仍有一定省力。
- RL supervisor 框架已跑通，但当前结果尚未稳定超过固定 `K=75/85`。

因此当前阶段更适合表述为：完成了 Skyhook 复现与 RL supervisor 工程验证；真实数据下固定中高 K 是强 baseline，RL 的价值需要在更复杂工况、执行器约束或实体实验中进一步验证。

## 目录说明

- `code/`：MATLAB / Simulink 主代码。
- `models/`：Simulink 模型文件。
- `docs/`：项目总览、阶段报告、汇报说明。
- `artifacts/`：轻量化实验结果、汇报图、CSV/MD 总结。
- `data/`：真实数据说明。大型 `.mat` 数据文件默认不提交到 Git。

## 大文件说明

仓库默认忽略 `.mat`、`.fig`、`.slxc` 等大型二进制文件。完整训练结果、agent、MATLAB figure 和真实测量数据保留在本地实验目录中。如需复现实验，请将对应 `.mat` 数据文件放回 `data/` 或脚本中指定的数据路径。

## 推荐入口

- 固定 K 扫描：`code/run_phase_d2_fixed_k_scan.m`
- 动作挡位检查：`code/run_phase_d2_action_gear_check.m`
- D2-v5 最小闭环：`code/run_phase_d2_v5_engineering_loop.m`
- 多 K 与 RL 对比：`code/run_trained_k_family_compare.m`
- 论文复现固定 K 趋势：`code/run_paper_long_reproduction.m`

