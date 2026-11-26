# Uncertainty for the leakage-with-rotation results: Brier contrasts and 7-day blocks (2 h, regular rotations, validation May–Jun 2025)

n = 80,460 validation flights (delay rate 0.267, 61 days), same predictions as step 6. 1000 bootstrap reps per block length; 7-day = circular moving blocks.
Constant-prediction Brier (validation delay rate): 0.196.

## Point estimates

| Model | Metric | C | W | WO | C + rotation | W + rotation | WO + rotation |
|---|---|---|---|---|---|---|---|
| Logistic regression | AP | 0.455 | 0.477 | 0.913 | 0.604 | 0.619 | 0.913 |
| Logistic regression | Brier | 0.180 | 0.177 | 0.065 | 0.157 | 0.153 | 0.065 |
| Random forest | AP | 0.470 | 0.494 | 0.888 | 0.620 | 0.634 | 0.882 |
| Random forest | Brier | 0.179 | 0.177 | 0.094 | 0.156 | 0.154 | 0.090 |

## AP leakage gain [95% CI]

| Model | Contrast | Without rotation (1-day) | With rotation (1-day) | Change (1-day) | Without rotation (7-day) | With rotation (7-day) | Change (7-day) |
|---|---|---|---|---|---|---|---|
| Logistic regression | W - C | +0.022 [+0.016, +0.028] | +0.015 [+0.011, +0.020] | -0.006 [-0.009, -0.003] | +0.022 [+0.016, +0.028] | +0.015 [+0.011, +0.021] | -0.006 [-0.009, -0.004] |
| Logistic regression | WO - C | +0.458 [+0.432, +0.484] | +0.310 [+0.293, +0.328] | -0.148 [-0.161, -0.136] | +0.458 [+0.440, +0.480] | +0.310 [+0.291, +0.332] | -0.148 [-0.160, -0.135] |
| Random forest | W - C | +0.024 [+0.018, +0.030] | +0.014 [+0.010, +0.018] | -0.010 [-0.013, -0.007] | +0.024 [+0.018, +0.029] | +0.014 [+0.010, +0.018] | -0.010 [-0.013, -0.007] |
| Random forest | WO - C | +0.418 [+0.396, +0.442] | +0.262 [+0.249, +0.276] | -0.156 [-0.170, -0.143] | +0.418 [+0.399, +0.443] | +0.262 [+0.244, +0.283] | -0.156 [-0.168, -0.144] |

## Brier change, leaky − clean [95% CI] (negative = leaky set has the lower, better Brier)

| Model | Contrast | Without rotation (1-day) | With rotation (1-day) | Change (1-day) | Without rotation (7-day) | With rotation (7-day) | Change (7-day) |
|---|---|---|---|---|---|---|---|
| Logistic regression | W - C | -0.0027 [-0.0035, -0.0019] | -0.0032 [-0.0042, -0.0023] | -0.0005 [-0.0007, -0.0002] | -0.0027 [-0.0034, -0.0020] | -0.0032 [-0.0040, -0.0024] | -0.0005 [-0.0008, -0.0002] |
| Logistic regression | WO - C | -0.1151 [-0.1210, -0.1091] | -0.0921 [-0.0970, -0.0872] | +0.0230 [+0.0212, +0.0248] | -0.1151 [-0.1240, -0.1066] | -0.0921 [-0.0981, -0.0864] | +0.0230 [+0.0194, +0.0266] |
| Random forest | W - C | -0.0021 [-0.0028, -0.0015] | -0.0023 [-0.0030, -0.0016] | -0.0001 [-0.0003, +0.0001] | -0.0021 [-0.0026, -0.0017] | -0.0023 [-0.0027, -0.0018] | -0.0001 [-0.0002, +0.0000] |
| Random forest | WO - C | -0.0851 [-0.0889, -0.0811] | -0.0659 [-0.0690, -0.0626] | +0.0192 [+0.0181, +0.0203] | -0.0851 [-0.0899, -0.0800] | -0.0659 [-0.0693, -0.0624] | +0.0192 [+0.0173, +0.0211] |
