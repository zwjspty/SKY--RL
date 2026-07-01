# Phase B Multiseed Evaluation

- Seeds: `[4441 4442 4443 4444 4445]`
- Tf: `10 s`

- Display label: `phase d2 v5 minloop strictfixed gate10 10 8 k75 85 100 d2v5 minloop simaligned fallback holdout`

- Strict composite gate (vel+VC+force): `1`

- Fixed baseline backend: `simulink`

| Case | Band velocity mean | RMS acc mean | RMS vel mean | RMS force mean | Vel improve vs passive | Force vs Offline Best | Acc delta vs Offline Best |
|---|---:|---:|---:|---:|---:|---:|---:|
| Passive | 3.738393e-06 | 1.085153e-04 | 5.504048e-06 | 0.000000e+00 | 0.00% | 0.00% | 554.18% |
| Nominal Fixed | 3.407674e-07 | 1.658795e-05 | 5.768221e-07 | 1.722404e+01 | 89.52% | 100.00% | 0.00% |
| Offline Best | 3.407674e-07 | 1.658795e-05 | 5.768221e-07 | 1.722404e+01 | 89.52% | 100.00% | 0.00% |
| RL-Supervisor | 3.670978e-07 | 1.719705e-05 | 6.104443e-07 | 1.604595e+01 | 88.91% | 93.16% | 3.67% |

| Case | Switch count mean | TV(K) mean | K=50 duty % | K=100 duty % |
|---|---:|---:|---:|---:|
| Passive | 0.00 | 0.000000e+00 | 0.00 | 0.00 |
| Nominal Fixed | 0.00 | 0.000000e+00 | 0.00 | 100.00 |
| Offline Best | 0.00 | 0.000000e+00 | 0.00 | 100.00 |
| RL-Supervisor | 22.40 | 3.250000e+02 | 0.00 | 28.89 |

## Phase B-2 Acceptance (Force-efficient near-best)

- RL velocity gap vs Offline Best: `5.83%` (target `<= 10.00%`) -> `PASS`
- RL VC-proxy gap vs Offline Best: `7.73%` (target `<= 10.00%`) -> `PASS`
- RL force reduction vs Offline Best: `6.84%` (target `>= 8.00%`) -> `FAIL`
- Composite gate mode: `Strict (velocity + VC + force)`
- Composite gate -> `FAIL`

## Interpretation Checklist

- If RL has lower `meanRmsVelocity` than Passive and is close to or better than the strongest fixed baseline, the velocity/VC proxy objective is working.
- If RL has much lower `meanRmsForce` than the strongest fixed baseline, the supervisor has a meaningful control-effort advantage.
- If RL has higher `meanRmsAcc` than the strongest fixed baseline, this is not automatic failure; interpret it as a multi-objective tradeoff that must be reported explicitly.
