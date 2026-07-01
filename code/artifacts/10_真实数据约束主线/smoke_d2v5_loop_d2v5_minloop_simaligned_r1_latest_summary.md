# D2-v5 最小闭环结果

- 主线口径: `Recording231.mat + paper+lowpass + simulink + K=100主基准`
- 固定K扫描: `[50 100]`
- 主训练动作: `[75 100]`
- 回退动作: `[60 100]`
- 是否触发回退: `FAIL`
- 选用分支: `main`

## Gate 阈值

- 筛选门: vel/VC <= 50.00%, force reduction >= -100.00%
- 最终门: vel/VC <= 50.00%, force reduction >= -100.00%

## 结果汇总

| Run | long vel gap % | long VC gap % | long force red % | holdout vel gap % | holdout VC gap % | holdout force red % | selected |
|---|---:|---:|---:|---:|---:|---:|---|
| main | 1.52 | -0.46 | 2.89 | 3.46 | 1.60 | 1.34 | PASS |

## 扫描产物

