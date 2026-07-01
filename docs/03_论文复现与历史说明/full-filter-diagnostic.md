# full filters / HPF / FRF-notch 诊断分析

本文记录当前阶段对论文复现中 `full_filters` 异常问题的排查过程。这里的 `full_filters` 指：

- 前向控制支路：高增益 skyhook PID + LPF + notch
- 反馈支路：HPF
- 简化实现中等效写入环路：`C = K * C_skyhook * LPF * HPF * notch`

本文重点不是宣布最终论文复现完成，而是解释为什么当前阶段不应把 `full_filters` 强行作为 baseline，并明确下一步研究路线。

---

## 1. 背景

我们目前已经完成了两层论文复现：

1. `theory`：论文 Eq.(10)-(19) 的刚体理论复现。
2. `long + lowpass`：长时随机相位带限激励 + LPF 工程口径复现。

这两条路线均能得到与论文一致的主趋势：

```text
K = 1 -> 10 -> 30 -> 50 -> 100
振动指标整体下降
K=100 最优或接近最优
```

但是当直接在简化刚体模型中加入 `HPF=1.5 Hz`，也就是进入 `full_filters` 口径时，结果反而变成：

```text
K=30/50/100 变差
K=1 或 K=10 更好
```

这与论文实验结论不一致，因此必须单独排查。

---

## 2. 论文结构复核

根据 PDF 原图复核，Figure 6 的结构为：

- `Reference` 与反馈信号比较。
- 高增益 skyhook 控制器在前向控制支路中。
- `LPF` 和 `Notch` 位于前向控制支路。
- `HPF` 位于反馈支路，用于处理加速度传感器零漂。
- `GB` 将地面加速度扰动转换为等效力扰动。
- `Gp` 是使用加速度输出定义的 plant。

论文闭环式应理解为：

```text
T_passive = Gp * GB
T_active  = Gp * GB / (1 + Gp * C)
```

其中：

```text
Gp = s^2 / (m*s^2 + c*s + k)
GB = (c*s + k) / s^2
```

这也与论文 Eq.(18)/(19) 的 PID 参数推导一致。

另外，论文 Eq.(19) 中：

```text
kp = c*c0/k
ki = c0
kd = m*c/k
```

项目中已将 `kd` 修正为 `m*c/k`。在当前默认 `c0=c` 时，数值上与旧写法相同；但为了后续研究 `c0` 或等效阻尼，必须使用论文公式。

---

## 3. 关键诊断结论

### 3.1 full_filters 失败不是评价指标错误

我们用 `run_paper_long_reproduction` 和 `run_closed_loop_pole_diagnostic` 分别检查了频域指标和闭环极点。

`lowpass` 口径下：

```text
K=1    stable
K=10   stable
K=30   stable
K=50   stable
K=100  stable
```

`full_filters` 口径下：

```text
K=1    stable
K=10   stable
K=30   unstable
K=50   unstable
K=100  unstable
```

典型主导极点如下：

```text
K=30   dominant pole =  0.186 + 6.744i
K=50   dominant pole =  0.414 + 5.696i
K=100  dominant pole =  0.549 + 4.527i
```

由于极点实部已经为正，说明问题不是“VC 算法看起来怪”，而是当前简化闭环确实失稳。

### 3.2 HPF 是主要触发因素

`run_highpass_sensitivity_diagnostic` 显示：

```text
fh <= 0.2 Hz:  Best K = 100
fh = 0.5 Hz:   Best K = 50
fh = 1.0 Hz:   Best K = 30
fh = 1.5 Hz:   Best K = 1
```

这说明 `fh=1.5 Hz` 的二阶高通滤波器在当前简化刚体模型中，会显著削弱 1-10 Hz 关键频段内的闭环控制效果，并引入低频闭环峰值。

论文实验中 `fh=1.5 Hz` 可以成立，说明它很可能依赖更完整的工程条件，例如真实 FRF、硬件滤波实现、notch 配置、传感器链路和实际激励谱，而不能直接等价塞进当前简化刚体模型。

### 3.3 notch 不是当前低频失稳的主钥匙

`run_frf_notch_diagnostic` 比较了四组：

```text
rigid_full_filters
flex_full_filters
flex_full_filters_notch
flex_notch_hpf_0p2
```

结果为：

```text
rigid_full_filters:
K=30/50/100 不稳定，Best stable K = 1

flex_full_filters:
K=30/50/100 仍然不稳定，Best stable K = 1

flex_full_filters_notch:
K=30/50/100 仍然不稳定，Best stable K = 1

flex_notch_hpf_0p2:
K=1/10/30/50/100 全部稳定，Best stable K = 50
K=100 稳定但稳定裕度较小
```

这说明：

- notch 对高频柔性模态有意义。
- 但当前不稳定主导极点在约 `0.7-1.1 Hz` 附近。
- notch 不能解决这个低频 HPF 引起的闭环问题。

因此，不能期待“随便加几个 notch”就让当前 `HPF=1.5 Hz + K=100` 在简化刚体模型中稳定。

### 3.4 c0 不是当前 VC 反转的根因

`run_c0_sensitivity_diagnostic` 显示，改变 `c0/c` 会影响加速度 RMS 和控制力度，但在 `full_filters + fh=1.5 Hz` 口径下，VC 指标仍然不能恢复论文趋势。

因此：

```text
c0 会影响动态响应，但不是当前 full_filters 失稳/VC 反转的主因。
```

---

## 4. 当前推荐决策

### 4.1 Phase A-2 主结果采用 long + lowpass

当前阶段建议将主 baseline 锁定为：

```text
run_paper_long_reproduction('FilterMode','lowpass', ...)
```

理由：

- 稳定。
- 能复现 `K` 增大改善 VC 的论文趋势。
- 使用了长时随机相位带限激励，更接近论文频域评价口径。
- 不会把尚未完整建模的 HPF/FRF/notch 问题强行混入 baseline。

### 4.2 full_filters 暂时降级为待验证工程项

当前不建议把 `full_filters` 写入主 baseline。

合理表述是：

```text
在仅使用简化刚体模型时，直接加入论文 HPF=1.5 Hz 会导致高 K 闭环低频失稳。
因此 full_filters 需要在引入真实 FRF、硬件滤波口径和完整 notch 设计后再作为工程复现项验证。
```

### 4.3 RL supervisor 不应在 unstable baseline 上训练

如果用当前 `full_filters` 作为 RL 环境，RL 会学到一些“不该学”的东西：

- 它可能只是避免高 K。
- 它可能退化成低 K 保守策略。
- 它无法公平继承论文 “K=100 高增益有效” 的主结论。

因此，第一版 RL supervisor 应该继承 `long + lowpass` 或 `theory/lowpass` 稳定主线，而不是继承当前 `full_filters`。

---

## 5. 对老师汇报时的建议说法

可以这样汇报：

> 我们先按论文 Eq.(10)-(19) 和 Z 向 Table 1 参数完成了刚体理论复现，结果显示 K 从 1 增加到 100 时，RMS 和 1/3 octave VC 指标持续改善，与论文主趋势一致。随后加入长时随机相位带限激励和 LPF 后，该趋势仍然保持。
>
> 但是，当在简化刚体模型中直接加入论文给出的 HPF=1.5 Hz 时，高 K 闭环在 1 Hz 左右出现低频失稳，极点诊断显示 K>=30 时主导极点进入右半平面。因此目前不能把 full filters 直接作为简化模型 baseline。
>
> 初步判断是：HPF=1.5 Hz 在论文实验中应当依赖真实 FRF、硬件链路和完整 notch/滤波设计，不能脱离这些工程条件直接放入二阶刚体模型。当前阶段我们将 long + lowpass 作为可解释复现主线，把 full filters 作为后续 FRF/平台迁移阶段继续验证。

---

## 6. 下一步实验建议

近期建议顺序：

1. 固定 `long + lowpass` 100 秒正式结果，作为 Phase A-2 主图。
2. 保存 `full_filters` 极点诊断结果，作为为什么不采用 full_filters baseline 的证据。
3. 进入离散模式 RL supervisor，动作先在稳定 K 模式族中切换。
4. 后续如果有真实 FRF 或老师提供 notch 参数，再重新打开 full filters 工程复现。

不建议近期继续做：

- 强行调 notch 让简化刚体 full_filters 看起来像论文。
- 在不稳定 full_filters 环境里训练 PPO。
- 直接进入连续 K 或 C+。

---

## 7. 已新增诊断入口

```matlab
run_paper_long_reproduction
run_highpass_sensitivity_diagnostic
run_c0_sensitivity_diagnostic
run_closed_loop_pole_diagnostic
run_frf_notch_diagnostic
```

推荐复查命令：

```matlab
poles_full = run_closed_loop_pole_diagnostic('FilterMode','full_filters');
poles_low = run_closed_loop_pole_diagnostic('FilterMode','lowpass');

hp_diag = run_highpass_sensitivity_diagnostic( ...
    'Tf', 10, ...
    'TransientSeconds', 2, ...
    'MakePlots', true);

frf_diag = run_frf_notch_diagnostic( ...
    'Tf', 10, ...
    'TransientSeconds', 2, ...
    'MakePlots', true);
```

---

## 8. 2026-04-18 当前状态补充

这份诊断文档现在的定位是：**解释为什么当前阶段不把 `full_filters` 作为主 baseline**，而不是否定论文中的完整工程结构。

今天进一步明确了三件事：

1. 论文传递函数主线已经能复现 `K=1 -> 100` 的改善趋势。
2. `full_filters` 的异常主要来自简化刚体模型中 `HPF=1.5 Hz` 引起的低频闭环失稳。
3. 新找到的“限定带宽白噪声激励”资料更接近论文实验激励口径，下一步应优先接入它，而不是继续强行调 `full_filters`。

因此当前研究路线更新为：

```text
Phase A 当前主线 = 论文传递函数 + 长时限定带宽激励 + theory/lowpass + 1/3 octave VC
full_filters = 后续真实 FRF / 硬件链路 / notch 参数明确后再验证
RL-supervisor = 等 Phase A baseline 锁定后再开始
```

后续如果老师提供真实 FRF、notch 参数或硬件滤波器实现细节，再重新打开 `full_filters` 工程复现。当前不要用它训练 PPO，也不要用它作为主 baseline 对照。
