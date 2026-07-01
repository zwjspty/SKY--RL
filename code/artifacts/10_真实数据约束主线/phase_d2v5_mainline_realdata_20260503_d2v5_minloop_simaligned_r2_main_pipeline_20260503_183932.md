# Phase B-2 Pipeline Summary

- Mode: `paper`
- Supervisor period: `0.05 s`
- Dwell seconds: `0.25 s`
- Filter mode: `lowpass`
- Normalizer profile: `realdata_constraint_v2`
- Reward scaling profile: `realdata_constraint_v2`
- Offline best policy: `fixed_k`
- Fixed baseline backend: `simulink`
- Offline best locked K: `100`
- Min dwell decisions: `4`
- Allow mode jump: `0`
- Jump-scaled switch penalty: `1`
- Reset optimizer state between stages: `1`
- Critic warmup episodes: `[10 25 40]`
- Strict composite gate(vel+VC+force): `1`
- Disturbance: `real_data` in [1.0, 80.0] Hz

## Curriculum Stages

| Stage | Tf (s) | Episodes |
|---:|---:|---:|
| 1 | 2 | 30 |
| 2 | 5 | 100 |
| 3 | 10 | 240 |

## Stage Baseline Snapshot

### Stage 1 (Tf=2 s)

| Case | VC | RMS acc | RMS vel | RMS force | Max 1/3 octave vel |
|---|---|---:|---:|---:|---:|
| Passive | VC-E | 8.978299e-05 | 4.630980e-06 | 0.000000e+00 | 3.010907e-06 |
| Nominal Fixed Skyhook | VC-H | 1.352889e-05 | 5.149854e-07 | 3.793753e+01 | 3.005021e-07 |
| Offline Best Fixed (K=100.00) | VC-H | 1.352889e-05 | 5.149854e-07 | 3.793753e+01 | 3.005021e-07 |
| RL-Supervisor | VC-H | 1.352889e-05 | 5.149854e-07 | 3.793753e+01 | 3.005021e-07 |

### Stage 2 (Tf=5 s)

| Case | VC | RMS acc | RMS vel | RMS force | Max 1/3 octave vel |
|---|---|---:|---:|---:|---:|
| Passive | VC-D | 1.167920e-04 | 6.476060e-06 | 0.000000e+00 | 3.891784e-06 |
| Nominal Fixed Skyhook | VC-H | 1.591455e-05 | 6.460584e-07 | 3.280931e+01 | 3.642205e-07 |
| Offline Best Fixed (K=100.00) | VC-H | 1.591455e-05 | 6.460584e-07 | 3.280931e+01 | 3.642205e-07 |
| RL-Supervisor | VC-H | 1.591455e-05 | 6.460584e-07 | 3.280931e+01 | 3.642205e-07 |

### Stage 3 (Tf=10 s)

| Case | VC | RMS acc | RMS vel | RMS force | Max 1/3 octave vel |
|---|---|---:|---:|---:|---:|
| Passive | VC-D | 1.160651e-04 | 5.910069e-06 | 0.000000e+00 | 4.150662e-06 |
| Nominal Fixed Skyhook | VC-H | 1.715394e-05 | 6.128117e-07 | 8.337261e+00 | 3.726172e-07 |
| Offline Best Fixed (K=100.00) | VC-H | 1.715394e-05 | 6.128117e-07 | 8.337261e+00 | 3.726172e-07 |
| RL-Supervisor | VC-H | 1.660768e-05 | 6.260933e-07 | 7.463750e+00 | 3.868493e-07 |

## Multiseed Short Horizon

_Skipped_

## Multiseed Long Horizon

| Case | Band vel mean | RMS acc mean | RMS vel mean | RMS force mean | Vel improve vs passive | Force vs Offline Best | Acc delta vs Offline Best |
|---|---:|---:|---:|---:|---:|---:|---:|
| Passive | 3.628769e-06 | 1.094010e-04 | 5.543280e-06 | 0.000000e+00 | 0.00% | 0.00% | 560.33% |
| Nominal Fixed | 3.334366e-07 | 1.656766e-05 | 5.881766e-07 | 1.288618e+01 | 89.39% | 100.00% | 0.00% |
| Offline Best | 3.334366e-07 | 1.656766e-05 | 5.881766e-07 | 1.288618e+01 | 89.39% | 100.00% | 0.00% |
| RL-Supervisor | 3.470082e-07 | 1.617299e-05 | 6.001425e-07 | 1.197570e+01 | 89.17% | 92.93% | -2.38% |

