# D2-v5 Engineering Loop Summary

- Mainline: `Recording231.mat + paper+lowpass + Simulink aligned + Fixed K=100`
- Gate (screen): vel/VC <= 50.00%, force >= -100.00%
- Gate (final): vel/VC <= 50.00%, force >= -100.00%
- R2 triggered: `FAIL`
- R2 trigger reason: `R1 final gate already passes; R2 skipped`
- Winner: `r1`

## R1/R2 Metrics

| Run | long vel gap % | long VC gap % | long force red % | holdout vel gap % | holdout VC gap % | holdout force red % | final pass | selected |
|---|---:|---:|---:|---:|---:|---:|---|---|
| r1 | 1.52 | -0.46 | 2.89 | 3.46 | 1.60 | 1.34 | PASS | PASS |

## Artifact Links

- Action gear check MD: `C:\Users\Administrator\Desktop\RL+SKY\rl-skyhook-mainline_精简主线_20260429\code\artifacts\10_真实数据约束主线\smoke_d2v5_loop_d2v5_minloop_simaligned_gearcheck_20260503_175612_summary.md`
- Fixed-K scan MD: `C:\Users\Administrator\Desktop\RL+SKY\rl-skyhook-mainline_精简主线_20260429\code\artifacts\10_真实数据约束主线\smoke_d2v5_loop_d2v5_minloop_simaligned_fixedk_scan_20260503_175628_summary.md`
- R1 minloop MD: `C:\Users\Administrator\Desktop\RL+SKY\rl-skyhook-mainline_精简主线_20260429\code\artifacts\10_真实数据约束主线\smoke_d2v5_loop_d2v5_minloop_simaligned_r1_20260503_175757_summary.md`
- Winner compare PNG: `C:\Users\Administrator\Desktop\RL+SKY\rl-skyhook-mainline_精简主线_20260429\code\artifacts\10_真实数据约束主线\smoke_d2v5_loop_d2v5_minloop_simaligned_winner_compare_20260503_175822.png`
- Winner compare CSV: `C:\Users\Administrator\Desktop\RL+SKY\rl-skyhook-mainline_精简主线_20260429\code\artifacts\10_真实数据约束主线\smoke_d2v5_loop_d2v5_minloop_simaligned_winner_compare_20260503_175822.csv`
