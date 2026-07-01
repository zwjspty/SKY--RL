# Phase B Multiseed Evaluation

- Seeds: `[4441 4442 4443 4444 4445]`
- Tf: `10 s`

- Display label: `phase d2 v3 realdata constraint first simaligned k100fix holdout`

- Strict composite gate (vel+VC+force): `1`

- Fixed baseline backend: `simulink`

| Case | Band velocity mean | RMS acc mean | RMS vel mean | RMS force mean | Vel improve vs passive | Force vs Offline Best | Acc delta vs Offline Best |
|---|---:|---:|---:|---:|---:|---:|---:|
| Passive | 3.738393e-06 | 1.085153e-04 | 5.504048e-06 | 0.000000e+00 | 0.00% | 0.00% | 554.18% |
| Nominal Fixed | 3.407674e-07 | 1.658795e-05 | 5.768221e-07 | 1.722404e+01 | 89.52% | 100.00% | 0.00% |
| Offline Best | 3.407674e-07 | 1.658795e-05 | 5.768221e-07 | 1.722404e+01 | 89.52% | 100.00% | 0.00% |
| RL-Supervisor | 4.180237e-07 | 2.392784e-05 | 7.379899e-07 | 1.193328e+01 | 86.59% | 69.28% | 44.25% |

## Phase B-2 Acceptance (Force-efficient near-best)

- RL velocity gap vs Offline Best: `27.94%` (target `<= 15.00%`) -> `FAIL`
- RL VC-proxy gap vs Offline Best: `22.67%` (target `<= 15.00%`) -> `FAIL`
- RL force reduction vs Offline Best: `30.72%` (target `>= 25.00%`) -> `PASS`
- Composite gate mode: `Strict (velocity + VC + force)`
- Composite gate -> `FAIL`

## Interpretation Checklist

- If RL has lower `meanRmsVelocity` than Passive and is close to or better than the strongest fixed baseline, the velocity/VC proxy objective is working.
- If RL has much lower `meanRmsForce` than the strongest fixed baseline, the supervisor has a meaningful control-effort advantage.
- If RL has higher `meanRmsAcc` than the strongest fixed baseline, this is not automatic failure; interpret it as a multi-objective tradeoff that must be reported explicitly.
