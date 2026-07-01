# D2 Action Gear Effectiveness Check

- Disturbance: `C:\Users\Administrator\Desktop\RL+SKY\Recording231.mat`
- K list: `[50 100]`
- Seeds: `4441`
- Target duty pass line: `95.0 %`
- ForceActionStrictFixed: `1`
- Row connection check: **PASS**
- Strict fixed-duty check: **PASS**

## LPF / HPF Assignment

| Action | K | LPF Hz | HPF Hz |
|---:|---:|---:|---:|
| 1 | 50 | 3.000 | 1.500 |
| 2 | 100 | 2.100 | 1.500 |

## Effectiveness Summary

| Action | Requested K | Actual median K | Target duty % | Switch count | TV(K) | Row connected | Strict fixed |
|---:|---:|---:|---:|---:|---:|---|---|
| 1 | 50 | 50.000 | 100.00 | 0.00 | 0.00 | PASS | PASS |
| 2 | 100 | 100.000 | 100.00 | 0.00 | 0.00 | PASS | PASS |

Interpretation: row connection PASS means the requested action index reaches the intended K row. Strict fixed FAIL for lower K usually means the controller starts from K=100 and walks down through dwell/jump limits before settling.
