# Reporting-lag sensitivity (with rotation, 2 h, regular rotations, validation May–Jun 2025)

n = 80,460 validation flights (delay rate 0.267), identical in every row. Clean predictors (weather, history, network, rotation) rebuilt with the lag; C, W and WO refit with the step-06 settings on the lagged clean predictors (W and WO add only the leaked variables). Flights with missing lagged weather (training + validation, set to the training median): L0 0, L15 48, L30 74, L60 95, wx60 95, bts60 0. Paired 1-day block bootstrap, 1000 reps.

## Table L1. AP of the clean model, and AP(C_L) − AP(C_0) [95% CI]

| Lag (min): weather / BTS | Logistic regression | Random forest |
|---|---|---|
| 0 / 0 (main analysis) | 0.604 | 0.620 |
| 15 / 15 | 0.591 (-0.0125 [-0.0148, -0.0102]) | 0.609 (-0.0110 [-0.0130, -0.0091]) |
| 30 / 30 | 0.578 (-0.0255 [-0.0286, -0.0223]) | 0.599 (-0.0217 [-0.0246, -0.0189]) |
| 60 / 60 | 0.550 (-0.0533 [-0.0578, -0.0484]) | 0.574 (-0.0467 [-0.0518, -0.0419]) |
| 60 / 0 (weather only) | 0.600 (-0.0040 [-0.0068, -0.0011]) | 0.616 (-0.0044 [-0.0066, -0.0024]) |
| 0 / 60 (BTS only) | 0.554 (-0.0493 [-0.0538, -0.0447]) | 0.578 (-0.0420 [-0.0469, -0.0377]) |

## Table L2. Weather leakage gain AP(W_L) − AP(C_L) [95% CI]

| Lag (min): weather / BTS | Logistic regression | Random forest |
|---|---|---|
| 0 / 0 (main analysis) | +0.015 [+0.011, +0.020] | +0.014 [+0.010, +0.018] |
| 15 / 15 | +0.016 [+0.012, +0.021] | +0.015 [+0.011, +0.019] |
| 30 / 30 | +0.018 [+0.013, +0.022] | +0.017 [+0.012, +0.021] |
| 60 / 60 | +0.019 [+0.013, +0.025] | +0.019 [+0.014, +0.024] |
| 60 / 0 (weather only) | +0.019 [+0.014, +0.025] | +0.018 [+0.014, +0.023] |
| 0 / 60 (BTS only) | +0.015 [+0.011, +0.020] | +0.014 [+0.010, +0.018] |

## Table L3. Weather + operational leakage gain AP(WO_L) − AP(C_L) [95% CI]

| Lag (min): weather / BTS | Logistic regression | Random forest |
|---|---|---|
| 0 / 0 (main analysis) | +0.310 [+0.293, +0.328] | +0.262 [+0.249, +0.276] |
| 15 / 15 | +0.322 [+0.305, +0.341] | +0.273 [+0.259, +0.287] |
| 30 / 30 | +0.335 [+0.317, +0.354] | +0.283 [+0.269, +0.298] |
| 60 / 60 | +0.362 [+0.343, +0.383] | +0.308 [+0.291, +0.324] |
| 60 / 0 (weather only) | +0.314 [+0.297, +0.332] | +0.266 [+0.253, +0.281] |
| 0 / 60 (BTS only) | +0.358 [+0.339, +0.379] | +0.303 [+0.287, +0.320] |

