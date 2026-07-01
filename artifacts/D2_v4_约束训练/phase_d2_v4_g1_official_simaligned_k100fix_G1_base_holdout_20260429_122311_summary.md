# Phase B Multiseed Evaluation

- Seeds: `[4441 4442 4443 4444 4445]`
- Tf: `10 s`

- Display label: `phase d2 v4 g1 official simaligned k100fix G1 base holdout`

- Strict composite gate (vel+VC+force): `1`

- Fixed baseline backend: `simulink`

| Case | Band velocity mean | RMS acc mean | RMS vel mean | RMS force mean | Vel improve vs passive | Force vs Offline Best | Acc delta vs Offline Best |
|---|---:|---:|---:|---:|---:|---:|---:|
| Passive | 3.738393e-06 | 1.085153e-04 | 5.504048e-06 | 0.000000e+00 | 0.00% | 0.00% | 554.18% |
| Nominal Fixed | 3.407674e-07 | 1.658795e-05 | 5.768221e-07 | 1.722404e+01 | 89.52% | 100.00% | 0.00% |
| Offline Best | 3.407674e-07 | 1.658795e-05 | 5.768221e-07 | 1.722404e+01 | 89.52% | 100.00% | 0.00% |
| RL-Supervisor | 4.140058e-07 | 1.901207e-05 | 6.907014e-07 | 1.563144e+01 | 87.45% | 90.75% | 14.61% |

## Phase B-2 Acceptance (Force-efficient near-best)

- RL velocity gap vs Offline Best: `19.74%` (target `<= 15.00%`) -> `FAIL`
- RL VC-proxy gap vs Offline Best: `21.49%` (target `<= 15.00%`) -> `FAIL`
- RL force reduction vs Offline Best: `9.25%` (target `>= 25.00%`) -> `FAIL`
- Composite gate mode: `Strict (velocity + VC + force)`
- Composite gate -> `FAIL`

## Interpretation Checklist

- If RL has lower `meanRmsVelocity` than Passive and is close to or better than the strongest fixed baseline, the velocity/VC proxy objective is working.
- If RL has much lower `meanRmsForce` than the strongest fixed baseline, the supervisor has a meaningful control-effort advantage.
- If RL has higher `meanRmsAcc` than the strongest fixed baseline, this is not automatic failure; interpret it as a multi-objective tradeoff that must be reported explicitly.
