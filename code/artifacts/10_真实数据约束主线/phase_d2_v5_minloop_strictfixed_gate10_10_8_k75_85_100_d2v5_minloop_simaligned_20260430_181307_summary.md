# D2-v5 最小闭环结果

- 主线口径: `Recording231.mat + paper+lowpass + simulink + K=100主基准`
- 固定K扫描: `[50 60 70 75 85 90 100]`
- 主训练动作: `[75 85 100]`
- 回退动作: `[60 75 90 100]`
- 是否触发回退: `PASS`
- 选用分支: `fallback`

## Gate 阈值

- 筛选门: vel/VC <= 10.00%, force reduction >= 8.00%
- 最终门: vel/VC <= 10.00%, force reduction >= 8.00%

## 结果汇总

| Run | long vel gap % | long VC gap % | long force red % | holdout vel gap % | holdout VC gap % | holdout force red % | selected |
|---|---:|---:|---:|---:|---:|---:|---|
| main | 1.52 | 2.61 | 6.48 | 2.14 | 3.60 | 5.07 | FAIL |
| fallback | 5.77 | 7.40 | 8.92 | 5.83 | 7.73 | 6.84 | PASS |

## 扫描产物

- Fixed-K aggregate CSV: `C:\Users\Administrator\Desktop\RL+SKY\rl-skyhook-mainline_精简主线_20260429\code\artifacts\10_真实数据约束主线\phase_d2_v5_minloop_strictfixed_gate10_10_8_k75_85_100_d2v5_minloop_simaligned_fixedk_scan_20260430_174155_aggregate.csv`
- Fixed-K summary MD: `C:\Users\Administrator\Desktop\RL+SKY\rl-skyhook-mainline_精简主线_20260429\code\artifacts\10_真实数据约束主线\phase_d2_v5_minloop_strictfixed_gate10_10_8_k75_85_100_d2v5_minloop_simaligned_fixedk_scan_20260430_174155_summary.md`
