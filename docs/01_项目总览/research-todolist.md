# 课题研究 TODO 清单

这份文档不是方法说明，也不是结果汇总。  
它的作用只有一个：**在后续研究过程中，随时把我们拉回主线**。

当你或我在某个小问题上纠结太久时，先回来看这份清单，确认：
- 当前阶段是什么
- 当前最重要的产出是什么
- 当前不该做什么
- 下一步最应该推进什么

---

## 2026-04-21 防迷失 checkpoint（Phase C-3 Freeze 已通过）

如果后面又开始纠结细节，先回到这几句话：

```text
我们现在不是在“证明这个 RL 还能不能跑起来”。
我们现在是在“冻结一个已通过 C1/C2/C3 验收的候选方案，并推进 C+ 增强”。
```

### 当前已经确认

- C1 周期对照 `50 ms` 与 `20 ms` 都通过，主线推荐 `50 ms`。
- C2 鲁棒性矩阵 `9/9` 场景全部通过（pass ratio `100%`）。
- C3 freeze 已通过：`candidateA_50ms` 已冻结，推荐 `period=50 ms`、`dwell=6`。
- `fixed_k=100` 口径下，RL 在速度/VC 指标与 offline best 持平或更优，同时控制力显著下降（约 `83%`）。

### 当前最重要 TODO

1. 固化 Phase C 结果文档（C1/C2/C3）与汇报材料。
2. 保持 `candidateA_50ms` 冻结配置，不再改 Phase B-2 主线配置。
3. 进入 C+ 设计与实验：只在冻结基线上做增量增强，不回退到早期高抖动配置。
4. 先做 C+ 的“安全增强项”（如固定结构下的参数映射/调度约束），再做更激进扩展。

### 当前不要做

- 不要再用旧 profile 混跑导致结论口径漂移。
- 不要在主线结果里混入 `auto_scan` 与 `fixed_k` 两种 offline 口径。
- 不要推翻冻结的 `period=50 ms, dwell=6`，除非出现新的 holdout 反例。

### 下一次打开项目时先执行

```matlab
cd('C:\Users\Administrator\Desktop\RL+SKY\rl-skyhook-mainline')
addpath(pwd)
addpath(fullfile(pwd, 'helpers'))
```

先验证冻结结果可复现（推荐 5 个 holdout seeds）：

```matlab
reportHoldout = evaluate_phase_b_multiseed(output.agent, ...
    'Mode','paper', ...
    'PaperRlFilterMode','lowpass', ...
    'PaperRlModeTable',[50 3.0 1.5; 100 2.1 1.5], ...
    'PaperModeNames',{'K=50','K=100'}, ...
    'PaperNominalFixed',[100;2.1;1.5], ...
    'OfflineBestPolicy','fixed_k', ...
    'OfflineBestFixedK',100, ...
    'Seeds',[4441 4442 4443 4444 4445], ...
    'Tf',10, ...
    'MakePlots',false, ...
    'SaveArtifacts',true, ...
    'Tag','phase_b2_candidateA_holdout');
```

## 2026-04-18 防迷失 checkpoint

如果后面又卡住，先回到这几句话：

```text
我们现在不是在证明 RL 已经有效。
我们现在是在证明论文 skyhook baseline 可以被严谨复现。
```

### 当前已经确认

- 论文传递函数主线已经跑通。
- `K=1/10/30/50/100` 家族趋势已经能画出来。
- `K` 增大改善振动/VC 的趋势在 `theory` 和 `lowpass` 口径下成立。
- `kd` 已按论文 Eq.(19) 修正为 `m*c/k`。
- `full_filters + HPF=1.5 Hz` 在简化刚体模型中会导致高 `K` 低频失稳。
- 新资料中的限定带宽白噪声激励方法需要接入主复现脚本。

### 当前最重要 TODO

1. 实现论文式 PSD 限定带宽白噪声激励生成器。
2. 用该激励重跑 `100 s` 论文复现。
3. 输出所有 `K` 曲线、1/3 octave VC、ASD/PSD、趋势图和统计表。
4. 将 `long + lowpass` 或理论一致口径固定为 Phase A 主 baseline。
5. 之后再开始离散模式 RL-supervisor。

### 当前不要做

- 不要马上训练 PPO。
- 不要在不稳定的 `full_filters` 环境中训练 RL。
- 不要把 `rmsAcc` 当成唯一结论。
- 不要为了复现论文趋势而随意调 notch。
- 不要把 `Nominal Fixed`、`Offline Best`、`K family` 混成一个含糊的 “Fixed Skyhook”。

### 下一次打开项目时先执行

```matlab
cd('C:\Users\Administrator\Desktop\RL+SKY\rl-skyhook-mainline')
addpath(pwd)
addpath(fullfile(pwd, 'helpers'))
```

然后先做：

```matlab
results = run_paper_long_reproduction( ...
    'FilterMode', 'lowpass', ...
    'Tf', 100, ...
    'TransientSeconds', 10, ...
    'MakePlots', true);
```

等论文式 PSD 激励接入后，再把这条命令切换到新的 `paper_psd` 激励口径。

当前已经接入后，下一条正式复现实验命令改为：

```matlab
results = run_paper_long_reproduction( ...
    'FilterMode', 'lowpass', ...
    'ExcitationType', 'paper_psd', ...
    'ExcitationBandHz', [1 80], ...
    'Tf', 100, ...
    'TransientSeconds', 10, ...
    'MakePlots', true);
```

该命令现在会自动保存 Phase A artifacts，包括：

- `phase_a_paper_reproduction_时间戳.mat`
- `phase_a_paper_reproduction_时间戳_summary.csv`
- `phase_a_paper_reproduction_时间戳_summary.md`
- `phase_a_paper_reproduction_时间戳_figure.png`
- `phase_a_paper_reproduction_时间戳_figure.fig`

如果你已经在 MATLAB 工作区里有 `results`，不用重跑，直接执行：

```matlab
artifactSummary = save_phase_a_results(results);
```

这条命令默认会用 `cfg.disturbance.rmsAccel` 自动换算 PSD level，保证量级和当前仿真一致。  
如果要复刻参考资料 `demo_2602028_1_20.m` 里的幅值口径，再显式加入：

```matlab
'PsdLevel', 0.2
```

如果 `PsdLevel = 0.2` 导致力或响应量级过大，不要马上改控制器；先把它记录为“激励单位/幅值口径待和老师确认”，再用默认 PSD 换算口径做数值稳定性对照。

---

## 0. 主线锚点

### 0.1 一句话主线

本课题不是重新发明一个新控制器，而是：

**先复现论文口径的 skyhook 主线和公平 baseline，再在其上做 RL-Supervisor 扩展。**

### 0.2 当前默认研究顺序

1. 先仿真
2. 先 baseline
3. 再 RL-Supervisor
4. 先离散模式 supervisor
5. 再连续 `K`
6. 最后再考虑 `C+` 和真实平台

### 0.3 当前默认比较对象

- `Passive`
- `Nominal Fixed Skyhook`
- `Offline Best Fixed Skyhook`
- `RL-Supervisor`

### 0.4 当前默认第一阶段 RL 口径

- 内层：论文 skyhook 主结构
- 外层：离散模式 RL-Supervisor
- supervisor 周期：`50 ms`
- observation：5 维窗口统计量
- reward：加速度主项 + 速度/控制力/切换/饱和惩罚

### 0.5 当前不该做的事

- 不要让 RL 每个控制采样点直接输出控制力
- 不要让 RL 高频改滤波器参数
- 不要只拿一个弱 fixed baseline 去证明 RL 有优势
- 不要让 reward 取代论文口径的正式评估指标
- 不要急着把真实平台接入当前主任务

---

## 1. 当前阶段判断

在开始任何新工作前，先判断自己处在哪个阶段。

### 阶段 A：论文口径 baseline 复现

特征：
- 还在确认 `Passive / Nominal / Offline Best`
- 还在确认 fixed family 是否合理
- 还没进入可靠的 RL 主结果

### 阶段 B：第一阶段 RL-Supervisor

特征：
- baseline 家族已经稳定
- 正在训练离散模式 supervisor
- 正在看 10 / 100 / 300 局结果

### 阶段 C：增强版

特征：
- 已有可信 RL-Supervisor 主结果
- 开始做 `20 ms vs 50 ms`
- 开始做连续 `K`
- 开始做 `C+`

### 阶段 D：真实平台迁移

特征：
- 仿真主线已经站稳
- 正在整理真实实验迁移条件
- 不是当前近期主任务

---

## 2. 必做 TODO

下面这些任务是主线刚需。没有完成前，不要自我感觉“已经做完主线了”。

### 2.1 baseline 主线

- [ ] 明确 `Nominal Fixed Skyhook` 的最终定义
- [ ] 明确 `Offline Best Fixed Skyhook` 的扫描空间
- [ ] 运行 baseline-only 研究
- [ ] 输出 baseline-only 图
- [ ] 输出 baseline-only 统计表
- [ ] 确认主图中不再混用“Fixed Skyhook”这个笼统名字
- [ ] 确认 `Offline Best` 不是人工主观挑值，而是明确定义的离线扫描结果

### 2.2 模型与环境

- [ ] 在 MATLAB R2022a 中成功执行 `rebuild_supervisor_model`
- [ ] 确认 paper 模式下模型能编译通过
- [ ] 确认 paper 模式下动作空间是离散模式，而不是连续 `Delta log(K)`
- [ ] 确认 supervisor 周期默认为 `50 ms`
- [ ] 确认 `K` 轨迹和控制力日志都能正确输出
- [ ] 确认 reward 量级正常，不出现爆炸

### 2.3 第一阶段 RL-Supervisor

- [ ] 10 局 smoke test 稳定
- [ ] 100 局训练出现可解释学习趋势
- [ ] 300 局训练完成
- [ ] 训练后输出单次评估图
- [ ] 训练后输出主对比图
- [ ] 核对 `Passive / Nominal / Offline Best / RL-Supervisor`
- [ ] 核对 `switch_count / switch_rate / TV(K)` 是否合理

### 2.4 文档

- [ ] 两次 Deep Research 结论写入文档
- [ ] 研究路线写入文档
- [ ] 当前 TODO 写入文档
- [ ] README 与当前主线一致
- [ ] method/evaluation 与当前主线一致

---

## 3. 每个阶段的验收标准

### 阶段 A 验收

只有当下面都满足，才能说阶段 A 完成：

- [ ] `Nominal Fixed` 稳定、可解释
- [ ] `Offline Best Fixed` 明确定义且能复现
- [ ] baseline-only 图可以直接放进论文
- [ ] baseline-only 统计表可以直接引用

如果这些没完成：
- 不要急着宣称 RL 比 fixed 更好
- 不要急着把主时间花在调 PPO 超参数上

### 阶段 B 验收

- [x] smoke 10 局稳定
- [x] 100 局 reward 有学习趋势
- [x] 300 局后 RL-Supervisor 至少能稳定对比 `Nominal Fixed`
- [x] RL 的控制力不过饱和
- [x] 模式切换不过度抖动
- [x] 结果图可解释

如果这些没完成：
- 不要急着进入连续 `K`
- 不要急着做 `C+`

### 阶段 C 验收

- [x] `20 ms vs 50 ms` 对照完成
- [ ] 连续 `K` 调度完成
- [ ] `C+` 完成
- [x] 至少一个增强项带来稳定改善（C2 `9/9` + C3 freeze PASS）

如果这些没完成：
- 不要急着写“RL 已经全面优于 fixed skyhook”

---

## 4. 结果检查清单

每次跑完实验后，先按下面顺序检查，不要直接凭感觉下结论。

### 4.1 先看 baseline 是否合理

- [ ] `Passive` 曲线是否合理
- [ ] `Nominal Fixed` 是否稳定
- [ ] `Offline Best` 是否真的优于或接近 `Nominal`
- [ ] 如果 fixed 明显炸掉，先怀疑 baseline 定义和参数，不要先怀疑 skyhook 原理

### 4.2 再看 RL 是否合理

- [ ] reward 是否在正常量级
- [ ] 控制力是否不过分大
- [ ] 模式切换是否过于频繁
- [ ] `TV(K)` 是否在下降
- [ ] 时域加速度/速度是否更平稳
- [ ] 频域低频峰是否改善

### 4.3 最后才问“有没有优势”

- [ ] 是否优于 `Nominal Fixed`
- [ ] 是否接近或优于 `Offline Best`
- [ ] 优势是来自更好的抑振，还是来自过大控制力
- [ ] 结果能否用论文语言解释

---

## 5. 防跑偏提醒

后续一旦出现下面这些想法，先停下来回看这节。

### 5.1 常见跑偏信号

- “不如先再堆一个更复杂的 reward”
- “不如直接让 RL 输出控制力”
- “不如先不管 baseline，先把 RL 训出来”
- “不如先做真实平台，仿真以后再说”
- “不如把滤波器参数也一起全交给 RL”

### 5.2 对应纠偏动作

如果出现这些跑偏信号，先做下面的事：

1. 打开这份 TODO
2. 先确认当前阶段
3. 看阶段验收标准是否真的完成
4. 如果前一阶段还没验收完，就不要开新坑
5. 优先推进“离主结论最近”的任务

---

## 6. 近期最优先任务

这是最近一段时间的真正主线，不要偏。

### P0

- [x] 在 R2022a 中重建 paper 模式模型
- [x] 跑 baseline-only 研究
- [x] 产出 baseline-only 图和统计表
- [x] 跑 paper 模式 10 局 smoke
- [x] 跑 paper 模式 100 局主训练
- [x] 跑 paper 模式 300 局课程式训练
- [x] 完成 C1/C2/C3 并冻结 `candidateA_50ms`

### P1

- [ ] 启动 C+ 第一版（在冻结候选上做增量增强，不改主 baseline）
- [ ] 给 C+ 定义单一主问题（建议：`K-f_lp` 联动映射）
- [ ] 产出 C+ 与 `candidateA_50ms` 的公平对照结果（同 seeds、同 gate）

### P2

- [ ] 连续 `K` 调度（仅在 C+ 第一版稳定后）
- [ ] 真实 FRF/notch 工程口径回接（full_filters 复现）
- [ ] 论文汇报版图表与结论整理（主文 + 附录）

---

## 7. 卡住时怎么回到主线

当你和我后面讨论到某个特别细的小点时，先问这 5 个问题：

1. 这个问题属于哪个阶段？
2. 它会不会影响当前阶段验收？
3. 如果不解决它，会不会挡住近期主结果？
4. 它是主线问题，还是增强版问题？
5. 它属于 baseline、RL、还是文档解释问题？

如果答案是：
- 不影响当前阶段验收
- 不挡住近期主结果
- 属于增强版或附加优化

那就先记下来，不要让它把主线带偏。

---

## 8. 当前文档索引

当你需要重新建立上下文时，优先看这几份：

- [README.md](../README.md)
- [method.md](./method.md)
- [evaluation.md](./evaluation.md)
- [deep-research-synthesis.md](./deep-research-synthesis.md)
- [research-roadmap.md](./research-roadmap.md)
- [research-workplan.md](./research-workplan.md)
- [phase-c1-period-compare-result.md](./phase-c1-period-compare-result.md)
- [phase-c2-robustness-result.md](./phase-c2-robustness-result.md)
- [phase-c3-freeze-result.md](./phase-c3-freeze-result.md)
- 本文档 [research-todolist.md](./research-todolist.md)

这几份文档一起构成当前课题的“主线锚点”。
