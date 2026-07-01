# D2-v5 Engineering Loop Summary

- Mainline: `Recording231.mat + paper+lowpass + Simulink aligned + Fixed K=100`
- Gate (screen): vel/VC <= 10.00%, force >= 6.00%
- Gate (final): vel/VC <= 10.00%, force >= 8.00%
- R2 triggered: `PASS`
- R2 trigger reason: `R1 final fails mainly due holdout force reduction < threshold`
- Winner: `r2`

## R1/R2 Metrics

| Run | long vel gap % | long VC gap % | long force red % | holdout vel gap % | holdout VC gap % | holdout force red % | final pass | selected |
|---|---:|---:|---:|---:|---:|---:|---|---|
| r1 | 5.77 | 7.40 | 8.92 | 5.83 | 7.73 | 6.84 | FAIL | FAIL |
| r2 | 4.36 | 5.52 | 7.36 | 2.89 | 3.59 | 5.28 | FAIL | PASS |

## Artifact Links

- Action gear check MD: `C:\Users\Administrator\Desktop\RL+SKY\rl-skyhook-mainline_精简主线_20260429\code\artifacts\10_真实数据约束主线\phase_d2v5_mainline_realdata_20260503_d2v5_minloop_simaligned_gearcheck_20260503_180052_summary.md`
- Fixed-K scan MD: `C:\Users\Administrator\Desktop\RL+SKY\rl-skyhook-mainline_精简主线_20260429\code\artifacts\10_真实数据约束主线\phase_d2v5_mainline_realdata_20260503_d2v5_minloop_simaligned_fixedk_scan_20260503_180312_summary.md`
- R1 minloop MD: `C:\Users\Administrator\Desktop\RL+SKY\rl-skyhook-mainline_精简主线_20260429\code\artifacts\10_真实数据约束主线\phase_d2v5_mainline_realdata_20260503_d2v5_minloop_simaligned_r1_20260503_182717_summary.md`
- R2 minloop MD: `C:\Users\Administrator\Desktop\RL+SKY\rl-skyhook-mainline_精简主线_20260429\code\artifacts\10_真实数据约束主线\phase_d2v5_mainline_realdata_20260503_d2v5_minloop_simaligned_r2_20260503_185200_summary.md`
- Winner compare PNG: `C:\Users\Administrator\Desktop\RL+SKY\rl-skyhook-mainline_精简主线_20260429\code\artifacts\10_真实数据约束主线\phase_d2v5_mainline_realdata_20260503_d2v5_minloop_simaligned_winner_compare_20260503_185325.png`
- Winner compare CSV: `C:\Users\Administrator\Desktop\RL+SKY\rl-skyhook-mainline_精简主线_20260429\code\artifacts\10_真实数据约束主线\phase_d2v5_mainline_realdata_20260503_d2v5_minloop_simaligned_winner_compare_20260503_185325.csv`
