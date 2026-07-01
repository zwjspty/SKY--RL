# Phase D1-v2 Real-data Calibration

D1-v2 is a calibration/induction step, not a training step. It fixes the real-data scale profile before D2-v2 training.

## Scope

- Data: `C:\Users\Administrator\Desktop\RL+SKY\Recording231.mat`
- Model line: `paper + lowpass`
- Fixed baseline backend: `simulink`
- Main fixed baseline: `K=100`
- Calibration fixed family: `[50 100]`
- Train seeds: `[2001 2002 2003 2004 2005 2006 2007 2008 2009 2010 2011 2012 2013 2014 2015 2016 2017 2018 2019 2020]`
- Validation seeds: `[3001 3002 3003 3004 3005]`
- Holdout seeds: `[4441 4442 4443 4444 4445]`
- Tf: `10 s`

## D1-v2 Gate

| gate | result |
|---|---|
| profile connected | PASS |
| no NaN / Inf | PASS |
| feature scale | PASS |
| reward balance | PASS |
| Simulink backend | PASS |
| overall | **PASS** |

## Active Normalizer Profile

- Profile loaded by `init_project`: `realdata_constraint_v2`

| feature | scale |
|---|---:|
| accRms | 2.000000e-05 |
| velRms | 8.500000e-07 |
| forceRms | 3.000000e+01 |
| bandLowRms | 8.000000e-07 |
| bandMidRms | 1.100000e-07 |
| bandHighRms | 1.000000e-08 |

## Active Reward Profile

- Profile loaded by `init_project`: `realdata_constraint_v2`

| component | class | weight |
|---|---|---:|
| acc | vibration | 0.1 |
| bandLow | vibration | 0.6 |
| bandMid | vibration | 1.4 |
| bandHigh | vibration | 0.3 |
| force | effort | 0.006 |
| switch | effort | 0.08 |
| dwell | effort | 0.16 |
| trend | effort | 0.08 |

## Normalized Feature Audit

| metric | scale | raw P50 | raw P95 | norm P50 | norm P95 | gate metric |
|---|---:|---:|---:|---:|---:|---|
| rmsAcc | 2.000000e-05 | 1.696985e-05 | 1.895215e-05 | 0.848 | 0.948 | yes |
| rmsVelocity | 8.500000e-07 | 6.559995e-07 | 8.187309e-07 | 0.772 | 0.963 | yes |
| rmsForce | 3.000000e+01 | 1.032148e+01 | 2.383393e+01 | 0.344 | 0.794 | yes |
| bandLowRms | 8.000000e-07 | 5.971954e-07 | 7.416655e-07 | 0.746 | 0.927 | yes |
| bandMidRms | 1.100000e-07 | 9.608927e-08 | 1.064642e-07 | 0.874 | 0.968 | yes |
| bandHighRms | 1.000000e-08 | 5.967091e-09 | 9.370579e-09 | 0.597 | 0.937 | no |

Note: `bandHighRms` is reported but not allowed to fail D1 because Recording231 is dominated by 1-10 Hz energy.

## Reward Contribution Audit

| component | class | weight | mean norm^2 | contribution |
|---|---|---:|---:|---:|
| acc | vibration | 0.1 | 7.286651e-01 | 7.286651e-02 |
| bandLow | vibration | 0.6 | 5.924131e-01 | 3.554479e-01 |
| bandMid | vibration | 1.4 | 7.503554e-01 | 1.050498e+00 |
| bandHigh | vibration | 0.3 | 4.234463e-01 | 1.270339e-01 |
| force | effort | 0.006 | 1.879512e-01 | 1.127707e-03 |
| switch | effort | 0.08 | 0.000000e+00 | 0.000000e+00 |
| dwell | effort | 0.16 | 0.000000e+00 | 0.000000e+00 |
| trend | effort | 0.08 | 0.000000e+00 | 0.000000e+00 |

- Vibration/VC contribution total: `1.605846e+00`
- Effort/switch/dwell contribution total: `1.127707e-03`
- Interpretation: vibration/VC must dominate, while force remains nonzero.

## Artifacts

- MAT: `C:\Users\Administrator\Desktop\RL+SKY\rl-skyhook-mainline\artifacts\10_真实数据约束主线\phase_d1_v2_realdata_calibration_simaligned_k100fix_20260428_164122.mat`
- Feature stats CSV: `C:\Users\Administrator\Desktop\RL+SKY\rl-skyhook-mainline\artifacts\10_真实数据约束主线\phase_d1_v2_realdata_calibration_simaligned_k100fix_20260428_164122_feature_stats.csv`
- Slice stats CSV: `C:\Users\Administrator\Desktop\RL+SKY\rl-skyhook-mainline\artifacts\10_真实数据约束主线\phase_d1_v2_realdata_calibration_simaligned_k100fix_20260428_164122_slice_stats.csv`
- Reward balance CSV: `C:\Users\Administrator\Desktop\RL+SKY\rl-skyhook-mainline\artifacts\10_真实数据约束主线\phase_d1_v2_realdata_calibration_simaligned_k100fix_20260428_164122_reward_balance.csv`
- Figure PNG: `C:\Users\Administrator\Desktop\RL+SKY\rl-skyhook-mainline\artifacts\10_真实数据约束主线\phase_d1_v2_realdata_calibration_simaligned_k100fix_20260428_164122_figure.png`
- Profile audit pack: `C:\Users\Administrator\Desktop\RL+SKY\rl-skyhook-mainline\artifacts\10_真实数据约束主线\normalizer_realdata_constraint_v2.mat`

## Decision

D1-v2 calibration passed. D2-v2 training may start using `realdata_constraint_v2`.

Old D2-D5 results produced from D1-v1 are exploratory failure results and should not be used as the current mainline.
