# Random forest recalibration (2 h, regular rotations, validation May–Jun 2025)

n = 80,460 validation flights (delay rate 0.267; training delay rate 0.191). Calibration maps fitted on training OOB predictions of the refit step-6 RF (max |refit − step 6| = 0). Constant-prediction Brier 0.196.

## Brier score by set

| Version | C_base | W_base | WO_base | C_rot | W_rot | WO_rot |
|---|---|---|---|---|---|---|
| Logistic regression | 0.1796 | 0.1769 | 0.0645 | 0.1566 | 0.1534 | 0.0645 |
| RF, raw | 0.1790 | 0.1769 | 0.0940 | 0.1564 | 0.1541 | 0.0905 |
| RF, Platt-scaled | 0.1763 | 0.1737 | 0.0744 | 0.1524 | 0.1495 | 0.0754 |
| RF, isotonic | 0.1762 | 0.1734 | 0.0737 | 0.1522 | 0.1493 | 0.0746 |

## Calibration slope (1 = ideal; > 1 = too conservative) and calibration-in-the-large (mean p − observed)

| Version | C_base | W_base | WO_base | C_rot | W_rot | WO_rot |
|---|---|---|---|---|---|---|
| Logistic regression | 0.93 / -0.042 | 0.95 / -0.040 | 0.90 / -0.008 | 0.92 / -0.036 | 0.94 / -0.033 | 0.90 / -0.008 |
| RF, raw | 1.46 / -0.022 | 1.51 / -0.020 | 2.19 / -0.010 | 1.49 / -0.020 | 1.52 / -0.018 | 2.00 / -0.009 |
| RF, Platt-scaled | 1.00 / -0.004 | 1.04 / -0.002 | 1.10 / +0.004 | 0.99 / -0.003 | 1.01 / -0.001 | 1.08 / +0.003 |
| RF, isotonic | 1.00 / -0.009 | 1.03 / -0.007 | 1.10 / +0.003 | 0.95 / -0.005 | 0.97 / -0.003 | 1.06 / +0.003 |

## AP by set (Platt is monotone, so AP is unchanged)

| Version | C_base | W_base | WO_base | C_rot | W_rot | WO_rot |
|---|---|---|---|---|---|---|
| Logistic regression | 0.455 | 0.477 | 0.913 | 0.604 | 0.619 | 0.913 |
| RF, raw | 0.470 | 0.494 | 0.888 | 0.620 | 0.634 | 0.882 |
| RF, Platt-scaled | 0.470 | 0.494 | 0.888 | 0.620 | 0.634 | 0.882 |
| RF, isotonic | 0.463 | 0.484 | 0.884 | 0.610 | 0.626 | 0.879 |

## Platt maps (fitted on training OOB): p = plogis(a + b * logit(p_rf))

| Set | a | b |
|---|---|---|
| C_base | 0.573 | 1.451 |
| W_base | 0.569 | 1.449 |
| WO_base | 0.971 | 1.993 |
| C_rot | 0.631 | 1.505 |
| W_rot | 0.623 | 1.502 |
| WO_rot | 0.846 | 1.857 |

## Brier change, leaky − clean [95% CI, 1000 reps] (negative = leaky set has the lower, better Brier)

| Version | Contrast | Without rotation (1-day) | With rotation (1-day) | Change (1-day) | Change (7-day) |
|---|---|---|---|---|---|
| Logistic regression | W - C | -0.0027 [-0.0035, -0.0019] | -0.0032 [-0.0042, -0.0023] | -0.0005 [-0.0007, -0.0002] | -0.0005 [-0.0008, -0.0002] |
| Logistic regression | WO - C | -0.1151 [-0.1210, -0.1091] | -0.0921 [-0.0970, -0.0872] | +0.0230 [+0.0212, +0.0248] | +0.0230 [+0.0194, +0.0266] |
| RF, raw | W - C | -0.0021 [-0.0028, -0.0015] | -0.0023 [-0.0030, -0.0016] | -0.0001 [-0.0003, +0.0001] | -0.0001 [-0.0002, +0.0000] |
| RF, raw | WO - C | -0.0851 [-0.0889, -0.0811] | -0.0659 [-0.0690, -0.0626] | +0.0192 [+0.0181, +0.0203] | +0.0192 [+0.0173, +0.0211] |
| RF, Platt-scaled | W - C | -0.0026 [-0.0036, -0.0018] | -0.0028 [-0.0038, -0.0019] | -0.0002 [-0.0004, +0.0001] | -0.0002 [-0.0004, +0.0000] |
| RF, Platt-scaled | WO - C | -0.1019 [-0.1066, -0.0971] | -0.0769 [-0.0807, -0.0732] | +0.0250 [+0.0234, +0.0267] | +0.0250 [+0.0220, +0.0281] |
