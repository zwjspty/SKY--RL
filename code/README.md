# RL-Skyhook Mainline

当前主线已经切换为“先重立论文复现主线，再推进 RL-Supervisor 扩展”。

默认研究路径：
- 阶段 A：论文口径 baseline 复现
- 阶段 B：离散模式 RL-Supervisor
- 阶段 C：连续 `K` 调度与 `C+` 增强
- 阶段 D：真实平台迁移预案

当前默认模式：
- `Mode = 'paper'`
- 内层采样时间：`Ts = 0.0002 s`
- 外层 supervisor 周期：`50 ms`
- 第一阶段动作：离散模式切换
- 第一阶段主 baseline：
  - `Passive`
  - `Nominal Fixed Skyhook`
  - `Offline Best Fixed Skyhook`
  - `RL-Supervisor`

保留但降级的过渡主线：
- `Mode = 'C'`
- `Mode = 'C+'`

这两条 legacy 连续参数主线不会删除，但不再作为近期主证据。

## 常用入口

- [init_project.m](./init_project.m)：初始化工程配置
- [run_baseline_study.m](./run_baseline_study.m)：复现论文口径 baseline 家族
- [train_agent.m](./train_agent.m)：训练 RL-Supervisor
- [evaluate_agent.m](./evaluate_agent.m)：单次评估
- [compare_baselines.m](./compare_baselines.m)：主基线对比
- [helpers/rebuild_supervisor_model.m](./helpers/rebuild_supervisor_model.m)：在 MATLAB R2022a 中重建主模型

## MATLAB R2022a 使用说明

不要用更高版本 MATLAB 重存 [TuningRL_Env.slx](./TuningRL_Env.slx)。

请始终在 MATLAB R2022a 中执行：

```matlab
cd('C:\Users\Administrator\Desktop\RL+SKY\rl-skyhook-mainline')
addpath(pwd)
addpath(fullfile(pwd, 'helpers'))
rebuild_supervisor_model
```

## 快速开始

先复现 baseline：

```matlab
cd('C:\Users\Administrator\Desktop\RL+SKY\rl-skyhook-mainline')
addpath(pwd)
addpath(fullfile(pwd, 'helpers'))
rebuild_supervisor_model
results = run_baseline_study;
```

再做第一阶段 RL-Supervisor：

```matlab
[agent, trainingStats, env, cfg] = train_agent('Stage', 'main', 'Mode', 'paper');
result = evaluate_agent(agent, [], true, 'Mode', 'paper');
results = compare_baselines(agent, 'Mode', 'paper');
```

## 常用训练命令

10 局 smoke：

```matlab
[agent, trainingStats] = train_agent('Stage', 'smoke', 'Mode', 'paper');
```

100 局主训练：

```matlab
[agent, trainingStats] = train_agent('Stage', 'main', 'Mode', 'paper');
```

300 局稳定训练：

```matlab
[agent, trainingStats] = train_agent('Stage', 'stable', 'Mode', 'paper');
```

legacy 连续 `RL-C`：

```matlab
[agent, trainingStats] = train_agent('Stage', 'main', 'Mode', 'C');
```

legacy 连续 `RL-C+`：

```matlab
[agent, trainingStats] = train_agent('Stage', 'main', 'Mode', 'C+');
```

## 文档

- [docs/method.md](./docs/method.md)：方法与阶段划分
- [docs/evaluation.md](./docs/evaluation.md)：评估口径与图表
- [docs/deep-research-synthesis.md](./docs/deep-research-synthesis.md)：两次 Deep Research 结论汇总
- [docs/research-roadmap.md](./docs/research-roadmap.md)：课题路线与下一步实验计划
