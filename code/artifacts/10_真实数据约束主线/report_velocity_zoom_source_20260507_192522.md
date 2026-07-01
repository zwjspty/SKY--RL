# Trained K-Family + RL Supervisor Compare

- Agent: `C:/Users/Administrator/Desktop/RL+SKY/rl-skyhook-mainline_精简主线_20260429/code/artifacts/10_真实数据约束主线/phase_d2v5_mainline_realdata_20260503_d2v5_minloop_simaligned_r2_fallback_agent_latest.mat`
- FilterMode: `lowpass`
- Tf: `2.000 s`
- TransientSeconds: `0.100 s`
- Disturbance: `C:/Users/Administrator/Desktop/RL+SKY/Recording231.mat`
- FixedBaselineBackend: `simulink`
- ForceActionStrictFixed: `1`
- Seed: `1234`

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
| Passive | 0.000 | VC-E | 3.010907e-06 | 8.978299e-05 | 4.630980e-06 | 0.000000e+00 | 0 | 0.000000e+00 |
| Fixed K=50 | 50.000 | VC-G | 4.911674e-07 | 1.455786e-05 | 7.199690e-07 | 2.595596e+01 | 0 | 0.000000e+00 |
| Fixed K=60 | 60.000 | VC-G | 4.246470e-07 | 1.411515e-05 | 6.453280e-07 | 2.905688e+01 | 0 | 0.000000e+00 |
| Fixed K=70 | 70.000 | VC-H | 3.761147e-07 | 1.385283e-05 | 5.948138e-07 | 3.173972e+01 | 0 | 0.000000e+00 |
| Fixed K=75 | 75.000 | VC-H | 3.565489e-07 | 1.376281e-05 | 5.756054e-07 | 3.294749e+01 | 0 | 0.000000e+00 |
| Fixed K=85 | 85.000 | VC-H | 3.242478e-07 | 1.363576e-05 | 5.456179e-07 | 3.513444e+01 | 0 | 0.000000e+00 |
| Fixed K=90 | 90.000 | VC-H | 3.107980e-07 | 1.359140e-05 | 5.338439e-07 | 3.612683e+01 | 0 | 0.000000e+00 |
| Fixed K=100 | 100.000 | VC-H | 3.005021e-07 | 1.352889e-05 | 5.149854e-07 | 3.793753e+01 | 0 | 0.000000e+00 |
| RL supervisor | 100.000 | VC-H | 3.005021e-07 | 1.352889e-05 | 5.149854e-07 | 3.793753e+01 | 0 | 0.000000e+00 |

## Artifacts

- Figure PNG: `C:/Users/Administrator/Desktop/RL+SKY/rl-skyhook-mainline_精简主线_20260429/code/artifacts/10_真实数据约束主线/report_velocity_zoom_source_20260507_192522.png`
- Summary CSV: `C:/Users/Administrator/Desktop/RL+SKY/rl-skyhook-mainline_精简主线_20260429/code/artifacts/10_真实数据约束主线/report_velocity_zoom_source_20260507_192522.csv`
