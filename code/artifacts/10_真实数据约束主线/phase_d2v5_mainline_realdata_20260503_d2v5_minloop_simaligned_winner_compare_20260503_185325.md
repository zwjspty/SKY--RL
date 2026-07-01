# Trained K-Family + RL Supervisor Compare

- Agent: `C:/Users/Administrator/Desktop/RL+SKY/rl-skyhook-mainline_精简主线_20260429/code/artifacts/10_真实数据约束主线/phase_d2v5_mainline_realdata_20260503_d2v5_minloop_simaligned_r2_fallback_agent_latest.mat`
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
| 60 | 2.731 | 1.500 |
| 70 | 2.523 | 1.500 |
| 75 | 2.435 | 1.500 |
| 85 | 2.283 | 1.500 |
| 90 | 2.217 | 1.500 |
| 100 | 2.100 | 1.500 |

## Summary

| Label | K median | VC | Band vel | RMS acc | RMS vel | RMS force | Switches | TV(K) |
|---|---:|---|---:|---:|---:|---:|---:|---:|
| Passive | 0.000 | VC-D | 3.539674e-06 | 1.261218e-04 | 6.222267e-06 | 0.000000e+00 | 0 | 0.000000e+00 |
| Fixed K=50 | 50.000 | VC-G | 5.106313e-07 | 1.942518e-05 | 8.501122e-07 | 7.439967e+00 | 0 | 0.000000e+00 |
| Fixed K=60 | 60.000 | VC-G | 4.375765e-07 | 1.898034e-05 | 7.795685e-07 | 8.001838e+00 | 0 | 0.000000e+00 |
| Fixed K=70 | 70.000 | VC-G | 3.991239e-07 | 1.874517e-05 | 7.335539e-07 | 8.501654e+00 | 0 | 0.000000e+00 |
| Fixed K=75 | 75.000 | VC-G | 3.951289e-07 | 1.867330e-05 | 7.165153e-07 | 8.730788e+00 | 0 | 0.000000e+00 |
| Fixed K=85 | 85.000 | VC-H | 3.894288e-07 | 1.858592e-05 | 6.905533e-07 | 9.152052e+00 | 0 | 0.000000e+00 |
| Fixed K=90 | 90.000 | VC-H | 3.874060e-07 | 1.856185e-05 | 6.806181e-07 | 9.345848e+00 | 0 | 0.000000e+00 |
| Fixed K=100 | 100.000 | VC-H | 3.844897e-07 | 1.853921e-05 | 6.650965e-07 | 9.703549e+00 | 0 | 0.000000e+00 |
| RL supervisor | 70.000 | VC-G | 3.915719e-07 | 1.917148e-05 | 7.409272e-07 | 8.687635e+00 | 9 | 8.000000e+01 |

## Artifacts

- Figure PNG: `C:/Users/Administrator/Desktop/RL+SKY/rl-skyhook-mainline_精简主线_20260429/code/artifacts/10_真实数据约束主线/phase_d2v5_mainline_realdata_20260503_d2v5_minloop_simaligned_winner_compare_20260503_185325.png`
- Summary CSV: `C:/Users/Administrator/Desktop/RL+SKY/rl-skyhook-mainline_精简主线_20260429/code/artifacts/10_真实数据约束主线/phase_d2v5_mainline_realdata_20260503_d2v5_minloop_simaligned_winner_compare_20260503_185325.csv`
