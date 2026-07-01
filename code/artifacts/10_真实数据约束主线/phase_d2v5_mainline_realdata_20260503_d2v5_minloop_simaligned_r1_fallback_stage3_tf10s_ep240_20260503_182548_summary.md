# Phase B RL-Supervisor Summary

- Disturbance: `real_data`
- Disturbance RMS: `1.066969e-04`

| Case | VC | RMS acc | RMS vel | RMS force | Peak force | Switches | TV(K) | Vel improve vs passive | Force vs Offline Best | Acc delta vs Offline Best |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Passive | VC-D | 1.160651e-04 | 5.910069e-06 | 0.000000e+00 | 0.000000e+00 | 0 | 0.000000e+00 | 0.00% | 0.00% | 576.61% |
| Nominal Fixed Skyhook | VC-H | 1.715394e-05 | 6.128117e-07 | 8.337261e+00 | 2.126827e+01 | 0 | 0.000000e+00 | 89.63% | 100.00% | 0.00% |
| Offline Best Fixed (K=100.00) | VC-H | 1.715394e-05 | 6.128117e-07 | 8.337261e+00 | 2.126827e+01 | 0 | 0.000000e+00 | 89.63% | 100.00% | 0.00% |
| RL-Supervisor | VC-G | 1.709914e-05 | 6.261858e-07 | 7.584354e+00 | 2.017175e+01 | 30 | 4.350000e+02 | 89.40% | 90.97% | -0.32% |

## Interpretation Notes

- Phase B does not require RL to beat fixed `K=100` on every metric.
- If RL achieves comparable velocity/VC performance with clearly lower control effort, it is a meaningful supervisor result.
- Always validate with multiseed and longer-horizon tests; do not conclude from a single short episode.
