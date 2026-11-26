# Leakage gain with and without aircraft rotation (2 h, regular rotations, validation May–Jun 2025)

n = 80,460 validation flights (delay rate 0.267), identical in every row. 1-day block bootstrap, 1000 reps. RF: clean settings tuned at 2 h, held fixed.

## AP

| Model | C | W | WO | C + rotation | W + rotation | WO + rotation |
|---|---|---|---|---|---|---|
| Logistic regression | 0.455 | 0.477 | 0.913 | 0.604 | 0.619 | 0.913 |
| Random forest | 0.470 | 0.494 | 0.888 | 0.620 | 0.634 | 0.882 |

## Leakage gain [95% CI]

| Model | Contrast | Without rotation | With rotation | Change (with − without) |
|---|---|---|---|---|
| Logistic regression | W − C | +0.022 [+0.016, +0.028] | +0.015 [+0.011, +0.020] | -0.006 [-0.009, -0.003] |
| Logistic regression | WO − C | +0.458 [+0.432, +0.484] | +0.310 [+0.293, +0.328] | -0.148 [-0.161, -0.136] |
| Random forest | W − C | +0.024 [+0.018, +0.030] | +0.014 [+0.010, +0.018] | -0.010 [-0.013, -0.007] |
| Random forest | WO − C | +0.418 [+0.396, +0.442] | +0.262 [+0.249, +0.276] | -0.156 [-0.170, -0.143] |
