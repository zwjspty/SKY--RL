# Phase B Multiseed Evaluation

- Seeds: `[1337 2337 3337]`
- Tf: `10 s`

- Display label: `Long Multiseed`

- Strict composite gate (vel+VC+force): `1`

- Fixed baseline backend: `simulink`

| Case | Band velocity mean | RMS acc mean | RMS vel mean | RMS force mean | Vel improve vs passive | Force vs Offline Best | Acc delta vs Offline Best |
|---|---:|---:|---:|---:|---:|---:|---:|
| Passive | 3.628769e-06 | 1.094010e-04 | 5.543280e-06 | 0.000000e+00 | 0.00% | 0.00% | 560.33% |
| Nominal Fixed | 3.334366e-07 | 1.656766e-05 | 5.881766e-07 | 1.288618e+01 | 89.39% | 100.00% | 0.00% |
| Offline Best | 3.334366e-07 | 1.656766e-05 | 5.881766e-07 | 1.288618e+01 | 89.39% | 100.00% | 0.00% |
| RL-Supervisor | 3.518586e-07 | 1.693293e-05 | 6.138345e-07 | 1.193736e+01 | 88.93% | 92.64% | 2.20% |

| Case | Switch count mean | TV(K) mean | K=50 duty % | K=100 duty % |
|---|---:|---:|---:|---:|
| Passive | 0.00 | 0.000000e+00 | 0.00 | 0.00 |
| Nominal Fixed | 0.00 | 0.000000e+00 | 0.00 | 100.00 |
| Offline Best | 0.00 | 0.000000e+00 | 0.00 | 100.00 |
| RL-Supervisor | 30.00 | 4.450000e+02 | 0.00 | 15.15 |

## Phase B-2 Acceptance (Force-efficient near-best)

- RL velocity gap vs Offline Best: `4.36%` (target `<= 10.00%`) -> `PASS`
- RL VC-proxy gap vs Offline Best: `5.52%` (target `<= 10.00%`) -> `PASS`
- RL force reduction vs Offline Best: `7.36%` (target `>= 6.00%`) -> `PASS`
- Composite gate mode: `Strict (velocity + VC + force)`
- Composite gate -> `PASS`

## Interpretation Checklist

- If RL has lower `meanRmsVelocity` than Passive and is close to or better than the strongest fixed baseline, the velocity/VC proxy objective is working.
- If RL has much lower `meanRmsForce` than the strongest fixed baseline, the supervisor has a meaningful control-effort advantage.
- If RL has higher `meanRmsAcc` than the strongest fixed baseline, this is not automatic failure; interpret it as a multi-objective tradeoff that must be reported explicitly.
