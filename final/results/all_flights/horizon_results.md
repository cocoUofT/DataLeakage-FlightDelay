# Final study (extension): prediction time and aircraft rotation — validation May–Jun 2025 — all flights

n = 82,833 validation flights (delay rate 0.280), identical at every prediction time. Bootstrap: 1000 reps over validation days.

**AP [95% CI] by prediction time**

| horizon | Logistic regression base | Logistic regression prev1 | Logistic regression rotation | Random forest base | Random forest prev1 | Random forest rotation |
|---|---|---|---|---|---|---|
| 12 h | 0.426 [0.392, 0.459] | 0.459 [0.428, 0.488] | 0.475 [0.446, 0.503] | 0.415 [0.383, 0.447] | 0.480 [0.454, 0.507] | 0.485 [0.458, 0.511] |
| 6 h | 0.427 [0.396, 0.458] | 0.463 [0.436, 0.491] | 0.491 [0.465, 0.517] | 0.436 [0.406, 0.469] | 0.493 [0.467, 0.520] | 0.516 [0.491, 0.541] |
| 4 h | 0.442 [0.411, 0.474] | 0.515 [0.487, 0.543] | 0.536 [0.509, 0.562] | 0.455 [0.424, 0.489] | 0.546 [0.520, 0.574] | 0.562 [0.537, 0.588] |
| 2 h | 0.472 [0.439, 0.505] | 0.628 [0.602, 0.651] | 0.628 [0.603, 0.651] | 0.482 [0.451, 0.515] | 0.636 [0.613, 0.659] | 0.641 [0.617, 0.664] |
| 1 h | 0.493 [0.461, 0.526] | 0.669 [0.646, 0.692] | 0.669 [0.646, 0.691] | 0.499 [0.468, 0.532] | 0.673 [0.650, 0.695] | 0.671 [0.648, 0.693] |
| 30 min | 0.506 [0.474, 0.539] | 0.681 [0.658, 0.704] | 0.681 [0.658, 0.703] | 0.506 [0.473, 0.540] | 0.693 [0.671, 0.714] | 0.693 [0.670, 0.714] |

**Paired differences in AP [95% CI]**

| comparison | model | horizon | cell |
|---|---|---|---|
| rotation - base | Logistic regression | 12 h | 0.049 [0.041, 0.056] |
| rotation - base | Logistic regression | 6 h | 0.064 [0.056, 0.071] |
| rotation - base | Logistic regression | 4 h | 0.094 [0.085, 0.103] |
| rotation - base | Logistic regression | 2 h | 0.156 [0.143, 0.168] |
| rotation - base | Logistic regression | 1 h | 0.175 [0.161, 0.189] |
| rotation - base | Logistic regression | 30 min | 0.176 [0.161, 0.189] |
| rotation - base | Random forest | 12 h | 0.070 [0.059, 0.079] |
| rotation - base | Random forest | 6 h | 0.080 [0.070, 0.089] |
| rotation - base | Random forest | 4 h | 0.107 [0.095, 0.118] |
| rotation - base | Random forest | 2 h | 0.159 [0.144, 0.173] |
| rotation - base | Random forest | 1 h | 0.172 [0.157, 0.188] |
| rotation - base | Random forest | 30 min | 0.187 [0.171, 0.203] |
| prev1 - base | Logistic regression | 12 h | 0.032 [0.026, 0.038] |
| prev1 - base | Logistic regression | 6 h | 0.037 [0.031, 0.042] |
| prev1 - base | Logistic regression | 4 h | 0.074 [0.066, 0.081] |
| prev1 - base | Logistic regression | 2 h | 0.156 [0.143, 0.168] |
| prev1 - base | Logistic regression | 1 h | 0.176 [0.161, 0.189] |
| prev1 - base | Logistic regression | 30 min | 0.176 [0.161, 0.189] |
| prev1 - base | Random forest | 12 h | 0.065 [0.056, 0.073] |
| prev1 - base | Random forest | 6 h | 0.058 [0.050, 0.065] |
| prev1 - base | Random forest | 4 h | 0.091 [0.082, 0.100] |
| prev1 - base | Random forest | 2 h | 0.154 [0.140, 0.168] |
| prev1 - base | Random forest | 1 h | 0.174 [0.158, 0.190] |
| prev1 - base | Random forest | 30 min | 0.187 [0.171, 0.203] |
| rotation - prev1 | Logistic regression | 12 h | 0.016 [0.014, 0.019] |
| rotation - prev1 | Logistic regression | 6 h | 0.028 [0.024, 0.032] |
| rotation - prev1 | Logistic regression | 4 h | 0.020 [0.017, 0.024] |
| rotation - prev1 | Logistic regression | 2 h | 0.000 [-0.000, 0.001] |
| rotation - prev1 | Logistic regression | 1 h | -0.000 [-0.000, -0.000] |
| rotation - prev1 | Logistic regression | 30 min | -0.000 [-0.000, 0.000] |
| rotation - prev1 | Random forest | 12 h | 0.005 [0.002, 0.007] |
| rotation - prev1 | Random forest | 6 h | 0.022 [0.019, 0.026] |
| rotation - prev1 | Random forest | 4 h | 0.015 [0.011, 0.019] |
| rotation - prev1 | Random forest | 2 h | 0.004 [0.003, 0.006] |
| rotation - prev1 | Random forest | 1 h | -0.002 [-0.002, -0.001] |
| rotation - prev1 | Random forest | 30 min | 0.000 [-0.000, 0.001] |
| horizon - 2h (rotation) | Logistic regression | 12 h | -0.153 [-0.165, -0.140] |
| horizon - 2h (rotation) | Logistic regression | 6 h | -0.137 [-0.143, -0.130] |
| horizon - 2h (rotation) | Logistic regression | 4 h | -0.092 [-0.097, -0.087] |
| horizon - 2h (rotation) | Logistic regression | 1 h | 0.041 [0.037, 0.045] |
| horizon - 2h (rotation) | Logistic regression | 30 min | 0.053 [0.049, 0.058] |
| horizon - 2h (rotation) | Random forest | 12 h | -0.156 [-0.165, -0.147] |
| horizon - 2h (rotation) | Random forest | 6 h | -0.125 [-0.132, -0.118] |
| horizon - 2h (rotation) | Random forest | 4 h | -0.079 [-0.084, -0.074] |
| horizon - 2h (rotation) | Random forest | 1 h | 0.030 [0.027, 0.033] |
| horizon - 2h (rotation) | Random forest | 30 min | 0.052 [0.048, 0.056] |
| oracle - rotation (2h) | Logistic regression | 2 h | 0.044 [0.041, 0.048] |
| oracle - rotation (2h) | Random forest | 2 h | 0.045 [0.041, 0.048] |

**Brier [95% CI] by prediction time** (constant reference = training delay rate: 0.2080)

| horizon | Logistic regression base | Logistic regression prev1 | Logistic regression rotation | Random forest base | Random forest prev1 | Random forest rotation |
|---|---|---|---|---|---|---|
| 12 h | 0.1890 [0.1816, 0.1973] | 0.1854 [0.1777, 0.1936] | 0.1836 [0.1760, 0.1917] | 0.1906 [0.1836, 0.1981] | 0.1847 [0.1777, 0.1922] | 0.1837 [0.1767, 0.1912] |
| 6 h | 0.1892 [0.1817, 0.1973] | 0.1849 [0.1776, 0.1930] | 0.1819 [0.1745, 0.1900] | 0.1891 [0.1821, 0.1966] | 0.1830 [0.1761, 0.1906] | 0.1802 [0.1735, 0.1877] |
| 4 h | 0.1884 [0.1808, 0.1964] | 0.1786 [0.1713, 0.1864] | 0.1760 [0.1689, 0.1837] | 0.1872 [0.1805, 0.1946] | 0.1763 [0.1700, 0.1834] | 0.1736 [0.1673, 0.1805] |
| 2 h | 0.1846 [0.1774, 0.1921] | 0.1590 [0.1531, 0.1656] | 0.1590 [0.1531, 0.1657] | 0.1843 [0.1778, 0.1914] | 0.1583 [0.1526, 0.1644] | 0.1586 [0.1529, 0.1648] |
| 1 h | 0.1813 [0.1744, 0.1883] | 0.1499 [0.1446, 0.1559] | 0.1499 [0.1446, 0.1559] | 0.1823 [0.1759, 0.1890] | 0.1512 [0.1462, 0.1568] | 0.1516 [0.1466, 0.1572] |
| 30 min | 0.1796 [0.1729, 0.1865] | 0.1465 [0.1412, 0.1524] | 0.1465 [0.1413, 0.1525] | 0.1814 [0.1750, 0.1879] | 0.1447 [0.1399, 0.1500] | 0.1448 [0.1400, 0.1501] |

**Paired Brier reductions [95% CI]** (positive = first model more accurate)

| comparison | model | horizon | cell |
|---|---|---|---|
| rotation - base | Logistic regression | 12 h | 0.0054 [0.0049, 0.0060] |
| rotation - base | Logistic regression | 6 h | 0.0073 [0.0065, 0.0080] |
| rotation - base | Logistic regression | 4 h | 0.0124 [0.0113, 0.0134] |
| rotation - base | Logistic regression | 2 h | 0.0256 [0.0236, 0.0275] |
| rotation - base | Logistic regression | 1 h | 0.0314 [0.0291, 0.0337] |
| rotation - base | Logistic regression | 30 min | 0.0331 [0.0308, 0.0353] |
| rotation - base | Random forest | 12 h | 0.0069 [0.0063, 0.0074] |
| rotation - base | Random forest | 6 h | 0.0089 [0.0082, 0.0096] |
| rotation - base | Random forest | 4 h | 0.0136 [0.0126, 0.0145] |
| rotation - base | Random forest | 2 h | 0.0257 [0.0240, 0.0273] |
| rotation - base | Random forest | 1 h | 0.0306 [0.0286, 0.0326] |
| rotation - base | Random forest | 30 min | 0.0366 [0.0342, 0.0388] |
| oracle - rotation (2h) | Logistic regression | 2 h | 0.0103 [0.0094, 0.0112] |
| oracle - rotation (2h) | Random forest | 2 h | 0.0113 [0.0105, 0.0121] |

**Calibration (diagnostic)**: mean prediction, calibration-in-the-large (mean - observed), slope, Brier after intercept shift

| model | set | horizon | mean_p | citl | slope | brier | brier_shifted |
|---|---|---|---|---|---|---|---|
| Logistic regression | base | 12 h | 0.244 | -0.037 | 1.02 | 0.1890 | 0.1875 |
| Logistic regression | base | 6 h | 0.240 | -0.041 | 0.98 | 0.1892 | 0.1874 |
| Logistic regression | base | 4 h | 0.233 | -0.048 | 0.96 | 0.1884 | 0.1860 |
| Logistic regression | base | 2 h | 0.236 | -0.044 | 0.95 | 0.1846 | 0.1825 |
| Logistic regression | base | 1 h | 0.240 | -0.040 | 0.98 | 0.1813 | 0.1795 |
| Logistic regression | base | 30 min | 0.239 | -0.041 | 1.01 | 0.1796 | 0.1777 |
| Logistic regression | rotation | 12 h | 0.241 | -0.039 | 0.98 | 0.1836 | 0.1818 |
| Logistic regression | rotation | 6 h | 0.237 | -0.043 | 0.94 | 0.1819 | 0.1799 |
| Logistic regression | rotation | 4 h | 0.233 | -0.047 | 0.92 | 0.1760 | 0.1737 |
| Logistic regression | rotation | 2 h | 0.242 | -0.038 | 0.93 | 0.1590 | 0.1575 |
| Logistic regression | rotation | 1 h | 0.246 | -0.034 | 0.95 | 0.1499 | 0.1486 |
| Logistic regression | rotation | 30 min | 0.249 | -0.032 | 0.95 | 0.1465 | 0.1455 |
| Random forest | base | 12 h | 0.261 | -0.019 | 1.36 | 0.1906 | 0.1900 |
| Random forest | base | 6 h | 0.257 | -0.023 | 1.41 | 0.1891 | 0.1883 |
| Random forest | base | 4 h | 0.256 | -0.024 | 1.43 | 0.1872 | 0.1863 |
| Random forest | base | 2 h | 0.258 | -0.022 | 1.45 | 0.1843 | 0.1834 |
| Random forest | base | 1 h | 0.261 | -0.019 | 1.44 | 0.1823 | 0.1816 |
| Random forest | base | 30 min | 0.263 | -0.017 | 1.46 | 0.1814 | 0.1808 |
| Random forest | rotation | 12 h | 0.259 | -0.021 | 1.46 | 0.1837 | 0.1829 |
| Random forest | rotation | 6 h | 0.254 | -0.026 | 1.47 | 0.1802 | 0.1791 |
| Random forest | rotation | 4 h | 0.256 | -0.024 | 1.48 | 0.1736 | 0.1725 |
| Random forest | rotation | 2 h | 0.260 | -0.020 | 1.45 | 0.1586 | 0.1579 |
| Random forest | rotation | 1 h | 0.265 | -0.016 | 1.38 | 0.1516 | 0.1511 |
| Random forest | rotation | 30 min | 0.268 | -0.013 | 1.33 | 0.1448 | 0.1445 |
