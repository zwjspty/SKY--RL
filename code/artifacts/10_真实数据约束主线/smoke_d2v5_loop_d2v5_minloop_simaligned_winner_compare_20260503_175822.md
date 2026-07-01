# Trained K-Family + RL Supervisor Compare

- Agent: `C:/Users/Administrator/Desktop/RL+SKY/rl-skyhook-mainline_精简主线_20260429/code/artifacts/10_真实数据约束主线/smoke_d2v5_loop_d2v5_minloop_simaligned_r1_main_agent_latest.mat`
- FilterMode: `lowpass`
- Tf: `2.000 s`
- TransientSeconds: `0.100 s`
- Disturbance: `C:/Users/Administrator/Desktop/RL+SKY/Recording231.mat`
- FixedBaselineBackend: `simulink`
- ForceActionStrictFixed: `1`
- Seed: `4441`

## Mode Table

| K | fLp (Hz) | fHp (Hz) |
|---:|---:|---:|
| 50 | 3.000 | 1.500 |
| 100 | 2.100 | 1.500 |

## Summary

| Label | K median | VC | Band vel | RMS acc | RMS vel | RMS force | Switches | TV(K) |
|---|---:|---|---:|---:|---:|---:|---:|---:|
| Passive | 0.000 | VC-D | 3.539674e-06 | 1.261218e-04 | 6.222267e-06 | 0.000000e+00 | 0 | 0.000000e+00 |
| Fixed K=50 | 50.000 | VC-G | 5.106313e-07 | 1.942518e-05 | 8.501122e-07 | 7.439967e+00 | 0 | 0.000000e+00 |
| Fixed K=100 | 100.000 | VC-H | 3.844897e-07 | 1.853921e-05 | 6.650965e-07 | 9.703549e+00 | 0 | 0.000000e+00 |
| RL supervisor | 100.000 | VC-G | 4.094872e-07 | 2.199724e-05 | 7.848306e-07 | 8.504441e+00 | 5 | 2.500000e+02 |

## Artifacts

- Figure PNG: `C:/Users/Administrator/Desktop/RL+SKY/rl-skyhook-mainline_精简主线_20260429/code/artifacts/10_真实数据约束主线/smoke_d2v5_loop_d2v5_minloop_simaligned_winner_compare_20260503_175822.png`
- Summary CSV: `C:/Users/Administrator/Desktop/RL+SKY/rl-skyhook-mainline_精简主线_20260429/code/artifacts/10_真实数据约束主线/smoke_d2v5_loop_d2v5_minloop_simaligned_winner_compare_20260503_175822.csv`
