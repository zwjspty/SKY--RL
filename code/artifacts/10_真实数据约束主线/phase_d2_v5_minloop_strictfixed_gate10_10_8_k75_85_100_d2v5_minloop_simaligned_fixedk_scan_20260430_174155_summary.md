# D2-v5 Fixed-K Family Scan

- Disturbance: `C:\Users\Administrator\Desktop\RL+SKY\Recording231.mat`
- K list: `[50 60 70 75 85 90 100]`
- Tf: `10 s`
- Long seeds: `[1337 2337 3337]`
- Holdout seeds: `[4441 4442 4443 4444 4445]`
- ForceActionStrictFixed: `1`

## LONG

| K | vel gap % | VC gap % | force reduction % | screen pass | final pass |
|---:|---:|---:|---:|---|---|
| 50 | 29.57 | 36.31 | 34.66 | FAIL | FAIL |
| 60 | 15.40 | 20.25 | 27.07 | FAIL | FAIL |
| 70 | 6.40 | 9.76 | 19.84 | PASS | PASS |
| 75 | 3.37 | 6.08 | 16.35 | PASS | PASS |
| 85 | -0.21 | 1.33 | 9.59 | PASS | PASS |
| 90 | -0.88 | 0.13 | 6.33 | FAIL | FAIL |
| 100 | 0.00 | 0.00 | 0.00 | FAIL | FAIL |

## HOLDOUT

| K | vel gap % | VC gap % | force reduction % | screen pass | final pass |
|---:|---:|---:|---:|---|---|
| 50 | 29.63 | 36.78 | 37.90 | FAIL | FAIL |
| 60 | 15.37 | 20.60 | 29.62 | FAIL | FAIL |
| 70 | 6.32 | 10.01 | 21.72 | FAIL | FAIL |
| 75 | 3.28 | 6.29 | 17.90 | PASS | PASS |
| 85 | -0.30 | 1.45 | 10.51 | PASS | PASS |
| 90 | -0.94 | 0.21 | 6.93 | FAIL | FAIL |
| 100 | 0.00 | 0.00 | 0.00 | FAIL | FAIL |

