# Phase B Multiseed Evaluation

- Seeds: `1337`
- Tf: `10 s`

- Display label: `Long Multiseed`

- Strict composite gate (vel+VC+force): `1`

- Fixed baseline backend: `simulink`

| Case | Band velocity mean | RMS acc mean | RMS vel mean | RMS force mean | Vel improve vs passive | Force vs Offline Best | Acc delta vs Offline Best |
|---|---:|---:|---:|---:|---:|---:|---:|
| Passive | 3.292644e-06 | 1.082715e-04 | 5.295886e-06 | 0.000000e+00 | 0.00% | 0.00% | 546.51% |
| Nominal Fixed | 3.037701e-07 | 1.674706e-05 | 5.742645e-07 | 1.572926e+01 | 89.16% | 100.00% | 0.00% |
| Offline Best | 3.037701e-07 | 1.674706e-05 | 5.742645e-07 | 1.572926e+01 | 89.16% | 100.00% | 0.00% |
| RL-Supervisor | 3.023773e-07 | 1.827716e-05 | 5.830146e-07 | 1.527452e+01 | 88.99% | 97.11% | 9.14% |

| Case | Switch count mean | TV(K) mean | K=50 duty % | K=100 duty % |
|---|---:|---:|---:|---:|
| Passive | 0.00 | 0.000000e+00 | 0.00 | 0.00 |
| Nominal Fixed | 0.00 | 0.000000e+00 | 0.00 | 100.00 |
| Offline Best | 0.00 | 0.000000e+00 | 0.00 | 100.00 |
| RL-Supervisor | 19.00 | 4.750000e+02 | 0.00 | 66.67 |

## Phase B-2 Acceptance (Force-efficient near-best)

- RL velocity gap vs Offline Best: `1.52%` (target `<= 50.00%`) -> `PASS`
- RL VC-proxy gap vs Offline Best: `-0.46%` (target `<= 50.00%`) -> `PASS`
- RL force reduction vs Offline Best: `2.89%` (target `>= -100.00%`) -> `PASS`
- Composite gate mode: `Strict (velocity + VC + force)`
- Composite gate -> `PASS`

## Interpretation Checklist

- If RL has lower `meanRmsVelocity` than Passive and is close to or better than the strongest fixed baseline, the velocity/VC proxy objective is working.
- If RL has much lower `meanRmsForce` than the strongest fixed baseline, the supervisor has a meaningful control-effort advantage.
- If RL has higher `meanRmsAcc` than the strongest fixed baseline, this is not automatic failure; interpret it as a multi-objective tradeoff that must be reported explicitly.
