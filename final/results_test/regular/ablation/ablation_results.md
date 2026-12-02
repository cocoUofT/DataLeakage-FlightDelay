# Grouped ablation of the clean predictors (2 h, regular rotations, test Jul–Sep 2025)

n = 116,029 evaluation flights (delay rate 0.245 = no-skill AP); reference = clean + rotation (51 predictors). 1-day block bootstrap, 1000 reps.

## AP by variant

| Variant | Predictors | LR AP | RF AP |
|---|---|---|---|
| full | 51 | 0.581 | 0.625 |
| drop_schedule | 42 | 0.592 | 0.618 |
| drop_history | 31 | 0.583 | 0.619 |
| drop_weather | 35 | 0.568 | 0.621 |
| drop_rotation | 45 | 0.414 | 0.461 |
| only_schedule | 9 | 0.370 | 0.394 |
| only_history | 20 | 0.386 | 0.423 |
| only_weather | 16 | 0.349 | 0.355 |
| only_rotation | 6 | 0.541 | 0.576 |

## AP lost when each group is removed [95% CI]

| Group | Logistic regression | Random forest |
|---|---|---|
| Schedule | -0.010 [-0.016, -0.004] | +0.007 [+0.005, +0.009] |
| History rates | -0.001 [-0.006, +0.004] | +0.005 [+0.000, +0.011] |
| Weather at cutoff | +0.013 [+0.010, +0.017] | +0.003 [+0.001, +0.005] |
| Aircraft rotation | +0.167 [+0.158, +0.177] | +0.164 [+0.153, +0.175] |
