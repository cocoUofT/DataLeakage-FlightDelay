# Data leakage in flight-delay prediction

*Channing Liu, Kexin (Coco) Liu, and Xinnan Zhao — STA2112H final project, Group 4*

**How much does information that is not yet available at prediction time inflate the measured performance
of models that predict arrival delays of at least 15 minutes, and how does this inflation depend on the
prediction time and on what the clean model already knows?**

## Start here

- **Final report**: [`final/Report.pdf`](final/Report.pdf) (source: `final/Report.qmd`, references: `final/references.bib`).
- **Final-study code**: `final/R/` (scripts 01–15, run in this order; see [`final/README.md`](final/README.md)).
- **Saved results**: `final/results_test/` (test period, the main results of the report) and `final/results/`
  (validation period). Every number in the report can be read from the summary files in these folders
  without running any code.

### Where each figure and table of the report comes from

All paths are under `final/`. "Test" outputs are in `results_test/regular/`, "validation" outputs in `results/regular/`.

| Report item | Script | Saved output |
|---|---|---|
| Table 1 (data periods), Table 8 (flight counts) | `R/01_build_inputs.R`, `R/03_fit_by_horizon.R keep`, `R/11_leakage_by_horizon.R build` | counts printed by the scripts |
| Table 3 (AP and Brier score at 2 h) | `R/11_leakage_by_horizon.R` | `leakage_horizon/metrics.csv`, `leakage_horizon/leakage_horizon_results.md` |
| Figure 1 (leakage gain at 2 h) | `R/10_fig_main_leakage.R` | `leakage_rotation/fig_leakage_gain_main.png` |
| Figure 2 (leakage gain by prediction time), Tables 6–7 | `R/11_leakage_by_horizon.R` | `leakage_horizon/fig_leakage_by_horizon.png`, `leakage_horizon/contrasts.csv` |
| Table 4 (with and without rotation), 7-day blocks | `R/11_leakage_by_horizon.R` | `leakage_horizon/contrasts.csv` |
| Figure 3 and Table 10 (grouped ablation) | `R/14_test_ablation.R` (test), `R/09_grouped_ablation.R` (validation) | `ablation/fig_ablation.png`, `ablation/ablation_results.md` |
| Table 5 (validation next to test) | `R/15_compare_validation_test.R` | `results_test/validation_vs_test.md` |
| Table 11 (reporting delays) | `R/13_reporting_lag.R` | `reporting_lag/lag_results.md` |
| Figure 4 (origin airports) | `R/12_airport_heterogeneity.R` | `leakage_rotation/fig_airport_heterogeneity.png`, `leakage_rotation/airport_heterogeneity_results.md` |
| Table 12 (random forest recalibration) | `R/11_leakage_by_horizon.R` (test), `R/08_rf_recalibration.R` (validation) | `leakage_horizon/metrics.csv`, `leakage_horizon/calibration_slopes.csv`, `leakage_rotation/rf_recalibration_results.md` |

Tables 2 and 9 of the report describe the information sets and the predictors; the predictor names are
defined in `final/R/final_helpers.R`.

## Repository layout

| Path | Contents |
|---|---|
| `final/` | **Final study**: report, R scripts, saved validation and test results. See `final/README.md`. |
| `data/processed/closed10/` | Prepared flight, history and weather files for the 10 airports (see its `README.md`). Input of the final study. |
| `data/raw/` | Raw BTS zips and per-station weather (git-ignored; rebuilt by the scripts below) |
| `config/` | `airports.csv` (study airports, weather stations, time zones) and `airport_timezones_all.csv` (all airports in the history files) |
| `scripts/` | Data download and preparation (Python 3: `01a`, `01b`, `02`; R: `02b`, `STA2112_Midway.Rmd`), the weather decoder, and the earlier (midway) analysis scripts `03`–`09` |
| `results/` | Results of the earlier (midway) analysis, random forest tuning (`results/tuning/`) and the first reporting-delay check |
| `midway/` | Midway checkpoint notes (feature availability table) |
| `proposal/` | October proposal: report, Atlanta January 2025 pilot scripts, data and results. Self-contained; see `proposal/README.md`. |

## How to reproduce

### 1. Software

- R 4.5.3 with `ranger` 0.18.0, `dplyr` 1.2.1, `tidyr` 1.3.2, `readr` 2.2.0, `ggplot2` 4.0.4, `lubridate` 1.9.5,
  `stringr` 1.6.0 (and `splines`, which comes with R). `glmnet` is needed only for the earlier analysis in `scripts/04_fit_midway.R`.
- Python 3 (standard library only) for the data download and preparation scripts.
- Quarto with a LaTeX installation (xelatex) to render the report.

### 2. Data

The prepared files in `data/processed/closed10/` are included, so the final study can be run without any
download. The raw files are public and are not redistributed here. To rebuild the prepared files from the
raw sources, run from the project root:

```bash
python3 scripts/01a_download_weather_10airports.py
python3 scripts/01b_build_closed10_flights.py 1 2 3 4 5 6 7 8 9
python3 scripts/01b_build_closed10_flights.py 2024-07 2024-08 2024-09 2024-10 2024-11 2024-12
python3 scripts/01b_build_closed10_flights.py --combine
python3 scripts/02_history_features.py events pre
python3 scripts/02_history_features.py events dev
python3 scripts/02_history_features.py events test
python3 scripts/02_history_features.py features
Rscript scripts/02b_network_features.R
# then knit scripts/STA2112_Midway.Rmd, which writes model_table_{dev,test}.csv.gz
```

Sources:

- [BTS Reporting Carrier On-Time Performance](https://www.transtats.bts.gov/Fields.asp?gnoyr_VQ=FGJ)
- [Iowa Environmental Mesonet ASOS/METAR archive](https://mesonet.agron.iastate.edu/request/download.phtml)

### 3. Final study

All commands run from the project root. The full list of commands for the validation analysis is in
`final/README.md`. The test evaluation, which gives the main results of the report, is one command:

```bash
bash final/run_test_evaluation.sh        # about one and a half hours on a laptop
```

Settings and seeds: the random forest uses 500 trees, 3 candidate predictors per split, a minimum node size
of 300 flights for splitting (`min.node.size`), and seed 924. Bootstrap replicate *b* (of 1000) uses seed 30000 + *b* for 1-day blocks and
36000 + *b* for 7-day blocks. Intermediate files are written to `final/data/` (git-ignored).

### 4. Report

```bash
quarto render final/Report.qmd
```

## Contributions

- **Channing Liu:** Proposed adding the Brier score as a secondary metric to evaluate predicted probabilities
  alongside ranking performance. Conducted leakage tests comparing the clean and leaky models, and led the
  weather subgroup and origin-airport subgroup analyses to assess robustness across weather conditions and
  the 10 hub airports. Checked and verified the numerical outputs, tables, and figures across the validation
  and test evaluations. Contributed to preparing the presentation slides as well as drafting and revising the
  final report.
- **Kexin Liu:** Proposed the original idea of measuring leakage from weather at departure time. Led the final
  study and designed the comparison across prediction times and clean models. Directed the construction of
  the rotation predictors and the removal of flights with aircraft swaps. Planned and ran the test
  evaluation, and compared the validation and test results. Checked the code, results, and methods of the
  final analyses. Prepared the presentation slides and speaking script, and wrote and revised the report.
  Organized the repository and the reproducibility materials.
- **Xinnan Zhao:** Contributed to the interpretation and review of experimental results. Prepared and refined the presentation slides and speaking scripts. Edited and revised the final report, refined the discussion of results, identified study limitations, and strengthened the conclusions. 

## Use of AI tools

We used Claude (Anthropic) and ChatGPT (OpenAI), two AI assistants. Both were used to help write and run R code 
for the final-study analyses, to search the literature, and to draft the outline of the presentation slides and 
this report, which the team then revised and rewrote. The team chose the research question and the design, checked 
the code and results, and is responsible for the content.
