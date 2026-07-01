# D2 Action Gear Effectiveness Check

- Disturbance: `C:\Users\Administrator\Desktop\RL+SKY\Recording231.mat`
- K list: `[50 60 70 75 85 90 100]`
- Seeds: `4441`
- Target duty pass line: `95.0 %`
- Overall: **FAIL**

## LPF / HPF Assignment

| Action | K | LPF Hz | HPF Hz |
|---:|---:|---:|---:|
| 1 | 50 | 3.000 | 1.500 |
| 2 | 60 | 2.820 | 1.500 |
| 3 | 70 | 2.640 | 1.500 |
| 4 | 75 | 2.550 | 1.500 |
| 5 | 85 | 2.370 | 1.500 |
| 6 | 90 | 2.280 | 1.500 |
| 7 | 100 | 2.100 | 1.500 |

## Effectiveness Summary

| Action | Requested K | Actual median K | Target duty % | Switch count | TV(K) | Pass |
|---:|---:|---:|---:|---:|---:|---|
| 1 | 50 | 50.000 | 83.33 | 6.00 | 50.00 | FAIL |
| 2 | 60 | 60.000 | 85.35 | 5.00 | 40.00 | FAIL |
| 3 | 70 | 70.000 | 87.37 | 4.00 | 30.00 | FAIL |
| 4 | 75 | 75.000 | 89.39 | 3.00 | 25.00 | FAIL |
| 5 | 85 | 85.000 | 91.41 | 2.00 | 15.00 | FAIL |
| 6 | 90 | 90.000 | 93.43 | 1.00 | 10.00 | FAIL |
| 7 | 100 | 100.000 | 100.00 | 0.00 | 0.00 | PASS |

If a lower K action fails because it starts at K=100 and slowly moves down, this is a dwell/initialization effect rather than a missing row in the mode table.
