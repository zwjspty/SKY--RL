# Phase B RL-Supervisor Summary

- Disturbance: `real_data`
- Disturbance RMS: `9.452072e-05`

| Case | VC | RMS acc | RMS vel | RMS force | Peak force | Switches | TV(K) | Vel improve vs passive | Force vs Offline Best | Acc delta vs Offline Best |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Passive | VC-D | 1.075615e-04 | 5.514716e-06 | 0.000000e+00 | 0.000000e+00 | 0 | 0.000000e+00 | 0.00% | 0.00% | 592.20% |
| Nominal Fixed Skyhook | VC-H | 1.553918e-05 | 5.979027e-07 | 2.079276e+01 | 3.372873e+01 | 0 | 0.000000e+00 | 89.16% | 100.00% | 0.00% |
| Offline Best Fixed (K=100.00) | VC-H | 1.553918e-05 | 5.979027e-07 | 2.079276e+01 | 3.372873e+01 | 0 | 0.000000e+00 | 89.16% | 100.00% | 0.00% |
| RL-Supervisor | VC-G | 2.657628e-05 | 7.781019e-07 | 1.975785e+01 | 3.163482e+01 | 2 | 5.000000e+01 | 85.89% | 95.02% | 71.03% |

## Interpretation Notes

- Phase B does not require RL to beat fixed `K=100` on every metric.
- If RL achieves comparable velocity/VC performance with clearly lower control effort, it is a meaningful supervisor result.
- Always validate with multiseed and longer-horizon tests; do not conclude from a single short episode.
