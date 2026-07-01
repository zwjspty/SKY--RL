# Phase B RL-Supervisor Summary

- Disturbance: `real_data`
- Disturbance RMS: `8.106465e-05`

| Case | VC | RMS acc | RMS vel | RMS force | Peak force | Switches | TV(K) | Vel improve vs passive | Force vs Offline Best | Acc delta vs Offline Best |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Passive | VC-E | 8.978299e-05 | 4.630980e-06 | 0.000000e+00 | 0.000000e+00 | 0 | 0.000000e+00 | 0.00% | 0.00% | 563.64% |
| Nominal Fixed Skyhook | VC-H | 1.352889e-05 | 5.149854e-07 | 3.793753e+01 | 4.755147e+01 | 0 | 0.000000e+00 | 88.88% | 100.00% | 0.00% |
| Offline Best Fixed (K=100.00) | VC-H | 1.352889e-05 | 5.149854e-07 | 3.793753e+01 | 4.755147e+01 | 0 | 0.000000e+00 | 88.88% | 100.00% | 0.00% |
| RL-Supervisor | VC-H | 1.352889e-05 | 5.149854e-07 | 3.793753e+01 | 4.755147e+01 | 0 | 0.000000e+00 | 88.88% | 100.00% | 0.00% |

## Interpretation Notes

- Phase B does not require RL to beat fixed `K=100` on every metric.
- If RL achieves comparable velocity/VC performance with clearly lower control effort, it is a meaningful supervisor result.
- Always validate with multiseed and longer-horizon tests; do not conclude from a single short episode.
