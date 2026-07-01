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
| RL-Supervisor | 3.852404e-07 | 1.991254e-05 | 6.931959e-07 | 1.188715e+01 | 87.49% | 92.25% | 20.19% |

## Phase B-2 Acceptance (Force-efficient near-best)

- RL velocity gap vs Offline Best: `17.86%` (target `<= 15.00%`) -> `FAIL`
- RL VC-proxy gap vs Offline Best: `15.54%` (target `<= 15.00%`) -> `FAIL`
- RL force reduction vs Offline Best: `7.75%` (target `>= 25.00%`) -> `FAIL`
- Composite gate mode: `Strict (velocity + VC + force)`
- Composite gate -> `FAIL`

## Interpretation Checklist

- If RL has lower `meanRmsVelocity` than Passive and is close to or better than the strongest fixed baseline, the velocity/VC proxy objective is working.
- If RL has much lower `meanRmsForce` than the strongest fixed baseline, the supervisor has a meaningful control-effort advantage.
- If RL has higher `meanRmsAcc` than the strongest fixed baseline, this is not automatic failure; interpret it as a multi-objective tradeoff that must be reported explicitly.
