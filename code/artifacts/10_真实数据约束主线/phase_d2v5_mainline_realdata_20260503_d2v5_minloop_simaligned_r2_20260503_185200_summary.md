# D2-v5 最小闭环结果

- 主线口径: `Recording231.mat + paper+lowpass + simulink + K=100主基准`
- 固定K扫描: `[50 60 70 75 85 90 100]`
- 主训练动作: `[75 85 100]`
- 回退动作: `[60 75 90 100]`
- 是否触发回退: `PASS`
- 选用分支: `fallback`

## Gate 阈值

- 筛选门: vel/VC <= 10.00%, force reduction >= 6.00%
- 最终门: vel/VC <= 10.00%, force reduction >= 8.00%

## 结果汇总

| Run | long vel gap % | long VC gap % | long force red % | holdout vel gap % | holdout VC gap % | holdout force red % | selected |
|---|---:|---:|---:|---:|---:|---:|---|
| main | 2.03 | 4.07 | 7.07 | 2.20 | 4.35 | 5.88 | FAIL |
| fallback | 4.36 | 5.52 | 7.36 | 2.89 | 3.59 | 5.28 | PASS |

## 扫描产物

