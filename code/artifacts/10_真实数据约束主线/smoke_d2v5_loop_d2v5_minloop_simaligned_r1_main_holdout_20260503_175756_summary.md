# Phase B Multiseed Evaluation

- Seeds: `4441`
- Tf: `1 s`

- Display label: `smoke d2v5 loop d2v5 minloop simaligned r1 main holdout`

- Strict composite gate (vel+VC+force): `1`

- Fixed baseline backend: `simulink`

| Case | Band velocity mean | RMS acc mean | RMS vel mean | RMS force mean | Vel improve vs passive | Force vs Offline Best | Acc delta vs Offline Best |
|---|---:|---:|---:|---:|---:|---:|---:|
| Passive | 4.762918e-06 | 1.174085e-04 | 6.452420e-06 | 0.000000e+00 | 0.00% | 0.00% | 561.26% |
| Nominal Fixed | 5.046080e-07 | 1.775516e-05 | 7.266595e-07 | 1.911200e+01 | 88.74% | 100.00% | 0.00% |
| Offline Best | 5.046080e-07 | 1.775516e-05 | 7.266595e-07 | 1.911200e+01 | 88.74% | 100.00% | 0.00% |
| RL-Supervisor | 5.126688e-07 | 2.036701e-05 | 7.518187e-07 | 1.885614e+01 | 88.35% | 98.66% | 14.71% |

| Case | Switch count mean | TV(K) mean | K=50 duty % | K=100 duty % |
|---|---:|---:|---:|---:|
| Passive | 0.00 | 0.000000e+00 | 0.00 | 0.00 |
| Nominal Fixed | 0.00 | 0.000000e+00 | 0.00 | 100.00 |
| Offline Best | 0.00 | 0.000000e+00 | 0.00 | 100.00 |
| RL-Supervisor | 1.00 | 2.500000e+01 | 0.00 | 66.67 |

## Phase B-2 Acceptance (Force-efficient near-best)

- RL velocity gap vs Offline Best: `3.46%` (target `<= 50.00%`) -> `PASS`
- RL VC-proxy gap vs Offline Best: `1.60%` (target `<= 50.00%`) -> `PASS`
- RL force reduction vs Offline Best: `1.34%` (target `>= -100.00%`) -> `PASS`
- Composite gate mode: `Strict (velocity + VC + force)`
- Composite gate -> `PASS`

## Interpretation Checklist

- If RL has lower `meanRmsVelocity` than Passive and is close to or better than the strongest fixed baseline, the velocity/VC proxy objective is working.
- If RL has much lower `meanRmsForce` than the strongest fixed baseline, the supervisor has a meaningful control-effort advantage.
- If RL has higher `meanRmsAcc` than the strongest fixed baseline, this is not automatic failure; interpret it as a multi-objective tradeoff that must be reported explicitly.
