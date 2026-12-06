# Reporting-lag sensitivity (with rotation, 2 h, regular rotations, test Jul–Sep 2025)

n = 116,029 evaluation flights (delay rate 0.245), identical in every row. Clean predictors (weather, history, network, rotation) rebuilt with the lag; C, W and WO refit with the step-06 settings on the lagged clean predictors (W and WO add only the leaked variables). Flights with missing lagged weather (training + validation, set to the training median): L0 0, L15 86, L30 128, L60 162, wx60 162, bts60 0. Paired 1-day block bootstrap, 1000 reps.

## Table L1. AP of the clean model, and AP(C_L) − AP(C_0) [95% CI]

| Lag (min): weather / BTS | Logistic regression | Random forest |
|---|---|---|
| 0 / 0 (main analysis) | 0.581 | 0.625 |
| 15 / 15 | 0.568 (-0.0131 [-0.0147, -0.0114]) | 0.614 (-0.0101 [-0.0115, -0.0087]) |
| 30 / 30 | 0.555 (-0.0269 [-0.0296, -0.0242]) | 0.603 (-0.0220 [-0.0244, -0.0197]) |
| 60 / 60 | 0.529 (-0.0521 [-0.0556, -0.0484]) | 0.580 (-0.0443 [-0.0482, -0.0408]) |
| 60 / 0 (weather only) | 0.576 (-0.0059 [-0.0075, -0.0041]) | 0.621 (-0.0039 [-0.0052, -0.0028]) |
| 0 / 60 (BTS only) | 0.536 (-0.0459 [-0.0497, -0.0423]) | 0.585 (-0.0397 [-0.0432, -0.0361]) |

## Table L2. Weather leakage gain AP(W_L) − AP(C_L) [95% CI]

| Lag (min): weather / BTS | Logistic regression | Random forest |
|---|---|---|
| 0 / 0 (main analysis) | +0.015 [+0.012, +0.018] | +0.010 [+0.008, +0.013] |
| 15 / 15 | +0.017 [+0.013, +0.021] | +0.012 [+0.009, +0.015] |
| 30 / 30 | +0.019 [+0.015, +0.023] | +0.013 [+0.011, +0.016] |
| 60 / 60 | +0.021 [+0.017, +0.026] | +0.015 [+0.012, +0.019] |
| 60 / 0 (weather only) | +0.021 [+0.017, +0.025] | +0.014 [+0.011, +0.017] |
| 0 / 60 (BTS only) | +0.015 [+0.011, +0.019] | +0.011 [+0.008, +0.013] |

## Table L3. Weather + operational leakage gain AP(WO_L) − AP(C_L) [95% CI]

| Lag (min): weather / BTS | Logistic regression | Random forest |
|---|---|---|
| 0 / 0 (main analysis) | +0.336 [+0.318, +0.353] | +0.263 [+0.249, +0.277] |
| 15 / 15 | +0.349 [+0.330, +0.367] | +0.272 [+0.258, +0.287] |
| 30 / 30 | +0.363 [+0.343, +0.382] | +0.284 [+0.269, +0.300] |
| 60 / 60 | +0.388 [+0.368, +0.407] | +0.306 [+0.290, +0.323] |
| 60 / 0 (weather only) | +0.342 [+0.323, +0.359] | +0.267 [+0.253, +0.281] |
| 0 / 60 (BTS only) | +0.382 [+0.362, +0.401] | +0.301 [+0.286, +0.318] |

