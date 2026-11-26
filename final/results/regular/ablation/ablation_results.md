# Grouped ablation of the clean predictors (2 h, regular rotations, validation May–Jun 2025)

n = 80,460 validation flights (delay rate 0.267 = no-skill AP); reference = clean + rotation (51 predictors). RF Brier after Platt scaling (training OOB). 1000 bootstrap reps.

## AP and Brier by variant

| Variant | Predictors | LR AP | RF AP | LR Brier | RF Brier |
|---|---|---|---|---|---|
| full | 51 | 0.604 | 0.620 | 0.1566 | 0.1524 |
| drop_schedule | 42 | 0.600 | 0.614 | 0.1571 | 0.1541 |
| drop_history | 31 | 0.581 | 0.616 | 0.1652 | 0.1586 |
| drop_weather | 35 | 0.592 | 0.607 | 0.1585 | 0.1552 |
| drop_rotation | 45 | 0.455 | 0.470 | 0.1796 | 0.1763 |
| only_schedule | 9 | 0.396 | 0.391 | 0.1918 | 0.1934 |
| only_history | 20 | 0.414 | 0.405 | 0.1835 | 0.1853 |
| only_weather | 16 | 0.365 | 0.368 | 0.1974 | 0.1974 |
| only_rotation | 6 | 0.550 | 0.582 | 0.1696 | 0.1625 |

## Loss from removing each group [95% CI]: AP(full) − AP(without group); Brier(without group) − Brier(full). Positive = the group adds unique information.

| Group | Model | AP loss (1-day) | AP loss (7-day) | Brier loss (1-day) | Brier loss (7-day) |
|---|---|---|---|---|---|
| Schedule | Logistic regression | +0.004 [-0.002, +0.009] | +0.004 [-0.003, +0.012] | +0.0005 [-0.0007, +0.0016] | +0.0005 [-0.0009, +0.0019] |
| Schedule | Random forest | +0.007 [+0.005, +0.008] | +0.007 [+0.005, +0.008] | +0.0017 [+0.0014, +0.0021] | +0.0017 [+0.0013, +0.0021] |
| History rates | Logistic regression | +0.023 [+0.017, +0.030] | +0.023 [+0.015, +0.030] | +0.0085 [+0.0065, +0.0108] | +0.0085 [+0.0062, +0.0111] |
| History rates | Random forest | +0.004 [-0.002, +0.010] | +0.004 [-0.001, +0.009] | +0.0063 [+0.0038, +0.0087] | +0.0063 [+0.0035, +0.0093] |
| Weather at cutoff | Logistic regression | +0.012 [+0.007, +0.017] | +0.012 [+0.008, +0.017] | +0.0019 [+0.0010, +0.0028] | +0.0019 [+0.0012, +0.0027] |
| Weather at cutoff | Random forest | +0.014 [+0.010, +0.018] | +0.014 [+0.010, +0.018] | +0.0029 [+0.0021, +0.0037] | +0.0029 [+0.0018, +0.0039] |
| Aircraft rotation | Logistic regression | +0.148 [+0.136, +0.161] | +0.148 [+0.135, +0.160] | +0.0230 [+0.0212, +0.0248] | +0.0230 [+0.0194, +0.0266] |
| Aircraft rotation | Random forest | +0.151 [+0.137, +0.166] | +0.151 [+0.138, +0.163] | +0.0239 [+0.0222, +0.0257] | +0.0239 [+0.0206, +0.0271] |
