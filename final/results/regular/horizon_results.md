# Final study (extension): prediction time and aircraft rotation — validation May–Jun 2025 — regular aircraft rotations only

n = 80,460 validation flights (delay rate 0.267), identical at every prediction time. Bootstrap: 1000 reps over validation days.

**AP [95% CI] by prediction time**

| horizon | Logistic regression base | Logistic regression prev1 | Logistic regression rotation | Random forest base | Random forest prev1 | Random forest rotation |
|---|---|---|---|---|---|---|
| 12 h | 0.410 [0.376, 0.443] | 0.413 [0.379, 0.445] | 0.434 [0.403, 0.465] | 0.410 [0.377, 0.441] | 0.441 [0.411, 0.470] | 0.449 [0.419, 0.476] |
| 6 h | 0.411 [0.381, 0.441] | 0.420 [0.390, 0.449] | 0.453 [0.426, 0.481] | 0.425 [0.395, 0.457] | 0.462 [0.433, 0.492] | 0.482 [0.454, 0.510] |
| 4 h | 0.425 [0.394, 0.456] | 0.482 [0.453, 0.512] | 0.505 [0.477, 0.532] | 0.446 [0.415, 0.478] | 0.517 [0.487, 0.546] | 0.535 [0.506, 0.562] |
| 2 h | 0.455 [0.423, 0.488] | 0.604 [0.577, 0.627] | 0.604 [0.577, 0.628] | 0.470 [0.438, 0.502] | 0.616 [0.591, 0.639] | 0.620 [0.595, 0.644] |
| 1 h | 0.477 [0.445, 0.510] | 0.651 [0.627, 0.674] | 0.651 [0.627, 0.674] | 0.486 [0.455, 0.518] | 0.653 [0.629, 0.676] | 0.653 [0.628, 0.675] |
| 30 min | 0.491 [0.459, 0.523] | 0.661 [0.637, 0.684] | 0.661 [0.637, 0.684] | 0.494 [0.462, 0.527] | 0.677 [0.653, 0.700] | 0.676 [0.652, 0.698] |

**Paired differences in AP [95% CI]**

| comparison | model | horizon | cell |
|---|---|---|---|
| rotation - base | Logistic regression | 12 h | 0.024 [0.020, 0.028] |
| rotation - base | Logistic regression | 6 h | 0.043 [0.036, 0.048] |
| rotation - base | Logistic regression | 4 h | 0.081 [0.072, 0.088] |
| rotation - base | Logistic regression | 2 h | 0.148 [0.136, 0.160] |
| rotation - base | Logistic regression | 1 h | 0.174 [0.160, 0.187] |
| rotation - base | Logistic regression | 30 min | 0.171 [0.158, 0.183] |
| rotation - base | Random forest | 12 h | 0.039 [0.033, 0.044] |
| rotation - base | Random forest | 6 h | 0.057 [0.049, 0.064] |
| rotation - base | Random forest | 4 h | 0.089 [0.079, 0.097] |
| rotation - base | Random forest | 2 h | 0.151 [0.137, 0.163] |
| rotation - base | Random forest | 1 h | 0.167 [0.152, 0.182] |
| rotation - base | Random forest | 30 min | 0.182 [0.167, 0.198] |
| prev1 - base | Logistic regression | 12 h | 0.002 [0.001, 0.004] |
| prev1 - base | Logistic regression | 6 h | 0.009 [0.006, 0.011] |
| prev1 - base | Logistic regression | 4 h | 0.058 [0.052, 0.063] |
| prev1 - base | Logistic regression | 2 h | 0.148 [0.136, 0.160] |
| prev1 - base | Logistic regression | 1 h | 0.174 [0.160, 0.188] |
| prev1 - base | Logistic regression | 30 min | 0.171 [0.158, 0.183] |
| prev1 - base | Random forest | 12 h | 0.032 [0.026, 0.036] |
| prev1 - base | Random forest | 6 h | 0.037 [0.032, 0.041] |
| prev1 - base | Random forest | 4 h | 0.070 [0.063, 0.077] |
| prev1 - base | Random forest | 2 h | 0.146 [0.133, 0.158] |
| prev1 - base | Random forest | 1 h | 0.167 [0.153, 0.182] |
| prev1 - base | Random forest | 30 min | 0.183 [0.168, 0.199] |
| rotation - prev1 | Logistic regression | 12 h | 0.022 [0.018, 0.025] |
| rotation - prev1 | Logistic regression | 6 h | 0.034 [0.029, 0.038] |
| rotation - prev1 | Logistic regression | 4 h | 0.023 [0.019, 0.027] |
| rotation - prev1 | Logistic regression | 2 h | 0.000 [-0.000, 0.001] |
| rotation - prev1 | Logistic regression | 1 h | -0.000 [-0.000, -0.000] |
| rotation - prev1 | Logistic regression | 30 min | -0.000 [-0.000, 0.000] |
| rotation - prev1 | Random forest | 12 h | 0.007 [0.005, 0.010] |
| rotation - prev1 | Random forest | 6 h | 0.020 [0.016, 0.024] |
| rotation - prev1 | Random forest | 4 h | 0.018 [0.014, 0.022] |
| rotation - prev1 | Random forest | 2 h | 0.005 [0.003, 0.007] |
| rotation - prev1 | Random forest | 1 h | -0.000 [-0.001, 0.000] |
| rotation - prev1 | Random forest | 30 min | -0.001 [-0.002, -0.001] |
| horizon - 2h (rotation) | Logistic regression | 12 h | -0.169 [-0.184, -0.154] |
| horizon - 2h (rotation) | Logistic regression | 6 h | -0.150 [-0.158, -0.142] |
| horizon - 2h (rotation) | Logistic regression | 4 h | -0.099 [-0.104, -0.093] |
| horizon - 2h (rotation) | Logistic regression | 1 h | 0.047 [0.043, 0.052] |
| horizon - 2h (rotation) | Logistic regression | 30 min | 0.057 [0.053, 0.062] |
| horizon - 2h (rotation) | Random forest | 12 h | -0.172 [-0.185, -0.160] |
| horizon - 2h (rotation) | Random forest | 6 h | -0.139 [-0.146, -0.130] |
| horizon - 2h (rotation) | Random forest | 4 h | -0.086 [-0.091, -0.079] |
| horizon - 2h (rotation) | Random forest | 1 h | 0.033 [0.030, 0.036] |
| horizon - 2h (rotation) | Random forest | 30 min | 0.056 [0.051, 0.060] |
| oracle - rotation (2h) | Logistic regression | 2 h | 0.048 [0.044, 0.051] |
| oracle - rotation (2h) | Random forest | 2 h | 0.046 [0.043, 0.050] |

**Brier [95% CI] by prediction time** (constant reference = training delay rate: 0.2018)

| horizon | Logistic regression base | Logistic regression prev1 | Logistic regression rotation | Random forest base | Random forest prev1 | Random forest rotation |
|---|---|---|---|---|---|---|
| 12 h | 0.1837 [0.1761, 0.1924] | 0.1834 [0.1757, 0.1921] | 0.1816 [0.1739, 0.1901] | 0.1849 [0.1776, 0.1929] | 0.1828 [0.1755, 0.1907] | 0.1819 [0.1745, 0.1898] |
| 6 h | 0.1838 [0.1763, 0.1923] | 0.1829 [0.1753, 0.1914] | 0.1797 [0.1720, 0.1883] | 0.1837 [0.1766, 0.1917] | 0.1807 [0.1735, 0.1887] | 0.1784 [0.1713, 0.1864] |
| 4 h | 0.1833 [0.1756, 0.1918] | 0.1765 [0.1689, 0.1848] | 0.1738 [0.1663, 0.1822] | 0.1815 [0.1748, 0.1893] | 0.1744 [0.1676, 0.1820] | 0.1718 [0.1651, 0.1793] |
| 2 h | 0.1796 [0.1722, 0.1876] | 0.1566 [0.1504, 0.1635] | 0.1566 [0.1504, 0.1635] | 0.1790 [0.1724, 0.1865] | 0.1562 [0.1504, 0.1627] | 0.1564 [0.1505, 0.1629] |
| 1 h | 0.1764 [0.1693, 0.1839] | 0.1470 [0.1415, 0.1534] | 0.1471 [0.1416, 0.1535] | 0.1770 [0.1705, 0.1841] | 0.1491 [0.1438, 0.1551] | 0.1491 [0.1438, 0.1551] |
| 30 min | 0.1746 [0.1677, 0.1821] | 0.1438 [0.1382, 0.1501] | 0.1438 [0.1382, 0.1501] | 0.1763 [0.1698, 0.1833] | 0.1421 [0.1371, 0.1477] | 0.1423 [0.1373, 0.1480] |

**Paired Brier reductions [95% CI]** (positive = first model more accurate)

| comparison | model | horizon | cell |
|---|---|---|---|
| rotation - base | Logistic regression | 12 h | 0.0022 [0.0018, 0.0025] |
| rotation - base | Logistic regression | 6 h | 0.0041 [0.0034, 0.0047] |
| rotation - base | Logistic regression | 4 h | 0.0095 [0.0085, 0.0104] |
| rotation - base | Logistic regression | 2 h | 0.0230 [0.0211, 0.0249] |
| rotation - base | Logistic regression | 1 h | 0.0293 [0.0271, 0.0315] |
| rotation - base | Logistic regression | 30 min | 0.0308 [0.0285, 0.0329] |
| rotation - base | Random forest | 12 h | 0.0030 [0.0027, 0.0033] |
| rotation - base | Random forest | 6 h | 0.0053 [0.0048, 0.0058] |
| rotation - base | Random forest | 4 h | 0.0098 [0.0090, 0.0105] |
| rotation - base | Random forest | 2 h | 0.0226 [0.0211, 0.0242] |
| rotation - base | Random forest | 1 h | 0.0279 [0.0259, 0.0298] |
| rotation - base | Random forest | 30 min | 0.0340 [0.0317, 0.0362] |
| oracle - rotation (2h) | Logistic regression | 2 h | 0.0105 [0.0097, 0.0115] |
| oracle - rotation (2h) | Random forest | 2 h | 0.0117 [0.0108, 0.0125] |

**Calibration (diagnostic)**: mean prediction, calibration-in-the-large (mean - observed), slope, Brier after intercept shift

| model | set | horizon | mean_p | citl | slope | brier | brier_shifted |
|---|---|---|---|---|---|---|---|
| Logistic regression | base | 12 h | 0.234 | -0.033 | 0.99 | 0.1837 | 0.1825 |
| Logistic regression | base | 6 h | 0.230 | -0.037 | 0.96 | 0.1838 | 0.1824 |
| Logistic regression | base | 4 h | 0.222 | -0.045 | 0.93 | 0.1833 | 0.1812 |
| Logistic regression | base | 2 h | 0.225 | -0.042 | 0.93 | 0.1796 | 0.1777 |
| Logistic regression | base | 1 h | 0.229 | -0.038 | 0.96 | 0.1764 | 0.1748 |
| Logistic regression | base | 30 min | 0.228 | -0.039 | 0.99 | 0.1746 | 0.1729 |
| Logistic regression | rotation | 12 h | 0.232 | -0.036 | 0.98 | 0.1816 | 0.1802 |
| Logistic regression | rotation | 6 h | 0.228 | -0.040 | 0.94 | 0.1797 | 0.1781 |
| Logistic regression | rotation | 4 h | 0.224 | -0.044 | 0.91 | 0.1738 | 0.1719 |
| Logistic regression | rotation | 2 h | 0.231 | -0.036 | 0.92 | 0.1566 | 0.1554 |
| Logistic regression | rotation | 1 h | 0.236 | -0.031 | 0.94 | 0.1471 | 0.1461 |
| Logistic regression | rotation | 30 min | 0.239 | -0.029 | 0.95 | 0.1438 | 0.1431 |
| Random forest | base | 12 h | 0.248 | -0.020 | 1.42 | 0.1849 | 0.1843 |
| Random forest | base | 6 h | 0.244 | -0.023 | 1.42 | 0.1837 | 0.1829 |
| Random forest | base | 4 h | 0.244 | -0.023 | 1.43 | 0.1815 | 0.1806 |
| Random forest | base | 2 h | 0.245 | -0.022 | 1.46 | 0.1790 | 0.1782 |
| Random forest | base | 1 h | 0.248 | -0.019 | 1.44 | 0.1770 | 0.1763 |
| Random forest | base | 30 min | 0.250 | -0.017 | 1.47 | 0.1763 | 0.1757 |
| Random forest | rotation | 12 h | 0.246 | -0.021 | 1.53 | 0.1819 | 0.1811 |
| Random forest | rotation | 6 h | 0.242 | -0.025 | 1.49 | 0.1784 | 0.1773 |
| Random forest | rotation | 4 h | 0.243 | -0.024 | 1.52 | 0.1718 | 0.1707 |
| Random forest | rotation | 2 h | 0.248 | -0.020 | 1.49 | 0.1564 | 0.1556 |
| Random forest | rotation | 1 h | 0.251 | -0.017 | 1.39 | 0.1491 | 0.1485 |
| Random forest | rotation | 30 min | 0.255 | -0.012 | 1.33 | 0.1423 | 0.1420 |
