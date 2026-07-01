# Phase B RL-Supervisor Summary

- Disturbance: `real_data`
- Disturbance RMS: `1.098275e-04`

| Case | VC | RMS acc | RMS vel | RMS force | Peak force | Switches | TV(K) | Vel improve vs passive | Force vs Offline Best | Acc delta vs Offline Best |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Passive | VC-D | 1.167920e-04 | 6.476060e-06 | 0.000000e+00 | 0.000000e+00 | 0 | 0.000000e+00 | 0.00% | 0.00% | 633.87% |
| Nominal Fixed Skyhook | VC-H | 1.591455e-05 | 6.460584e-07 | 3.280931e+01 | 4.967959e+01 | 0 | 0.000000e+00 | 90.02% | 100.00% | 0.00% |
| Offline Best Fixed (K=100.00) | VC-H | 1.591455e-05 | 6.460584e-07 | 3.280931e+01 | 4.967959e+01 | 0 | 0.000000e+00 | 90.02% | 100.00% | 0.00% |
| RL-Supervisor | VC-H | 1.591455e-05 | 6.460584e-07 | 3.280931e+01 | 4.967959e+01 | 0 | 0.000000e+00 | 90.02% | 100.00% | 0.00% |

## Interpretation Notes

- Phase B does not require RL to beat fixed `K=100` on every metric.
- If RL achieves comparable velocity/VC performance with clearly lower control effort, it is a meaningful supervisor result.
- Always validate with multiseed and longer-horizon tests; do not conclude from a single short episode.
