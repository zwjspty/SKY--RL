# Phase B-2 Pipeline Summary

- Mode: `paper`
- Supervisor period: `0.05 s`
- Dwell seconds: `0.3 s`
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
- Critic warmup episodes: `[1 1 1]`
- Strict composite gate(vel+VC+force): `1`
- Disturbance: `real_data` in [1.0, 80.0] Hz

## Curriculum Stages

| Stage | Tf (s) | Episodes |
|---:|---:|---:|
| 1 | 1 | 1 |
| 2 | 1 | 1 |
| 3 | 1 | 1 |

## Stage Baseline Snapshot

### Stage 1 (Tf=1 s)

| Case | VC | RMS acc | RMS vel | RMS force | Max 1/3 octave vel |
|---|---|---:|---:|---:|---:|
| Passive | VC-D | 1.075615e-04 | 5.514716e-06 | 0.000000e+00 | 3.382342e-06 |
| Nominal Fixed Skyhook | VC-H | 1.553918e-05 | 5.979027e-07 | 2.079276e+01 | 3.401138e-07 |
| Offline Best Fixed (K=100.00) | VC-H | 1.553918e-05 | 5.979027e-07 | 2.079276e+01 | 3.401138e-07 |
| RL-Supervisor | VC-G | 2.657628e-05 | 7.781019e-07 | 1.975785e+01 | 4.760421e-07 |

### Stage 2 (Tf=1 s)

| Case | VC | RMS acc | RMS vel | RMS force | Max 1/3 octave vel |
|---|---|---:|---:|---:|---:|
| Passive | VC-D | 1.075615e-04 | 5.514716e-06 | 0.000000e+00 | 3.382342e-06 |
| Nominal Fixed Skyhook | VC-H | 1.553918e-05 | 5.979027e-07 | 2.079276e+01 | 3.401138e-07 |
| Offline Best Fixed (K=100.00) | VC-H | 1.553918e-05 | 5.979027e-07 | 2.079276e+01 | 3.401138e-07 |
| RL-Supervisor | VC-G | 2.657628e-05 | 7.781019e-07 | 1.975785e+01 | 4.760421e-07 |

### Stage 3 (Tf=1 s)

| Case | VC | RMS acc | RMS vel | RMS force | Max 1/3 octave vel |
|---|---|---:|---:|---:|---:|
| Passive | VC-D | 1.075615e-04 | 5.514716e-06 | 0.000000e+00 | 3.382342e-06 |
| Nominal Fixed Skyhook | VC-H | 1.553918e-05 | 5.979027e-07 | 2.079276e+01 | 3.401138e-07 |
| Offline Best Fixed (K=100.00) | VC-H | 1.553918e-05 | 5.979027e-07 | 2.079276e+01 | 3.401138e-07 |
| RL-Supervisor | VC-G | 2.657628e-05 | 7.781019e-07 | 1.975785e+01 | 4.760421e-07 |

## Multiseed Short Horizon

_Skipped_

## Multiseed Long Horizon

| Case | Band vel mean | RMS acc mean | RMS vel mean | RMS force mean | Vel improve vs passive | Force vs Offline Best | Acc delta vs Offline Best |
|---|---:|---:|---:|---:|---:|---:|---:|
| Passive | 3.292644e-06 | 1.082715e-04 | 5.295886e-06 | 0.000000e+00 | 0.00% | 0.00% | 546.51% |
| Nominal Fixed | 3.037701e-07 | 1.674706e-05 | 5.742645e-07 | 1.572926e+01 | 89.16% | 100.00% | 0.00% |
| Offline Best | 3.037701e-07 | 1.674706e-05 | 5.742645e-07 | 1.572926e+01 | 89.16% | 100.00% | 0.00% |
| RL-Supervisor | 3.023773e-07 | 1.827716e-05 | 5.830146e-07 | 1.527452e+01 | 88.99% | 97.11% | 9.14% |

