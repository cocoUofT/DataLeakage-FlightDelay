# Final study: leakage gain by prediction time and clean model

This folder holds the final study: the report, the R scripts, and the saved results.

- `Report.pdf` / `Report.qmd` / `references.bib`: the final report and its source.
- `R/`: scripts 01–15 (run in this order) and `final_helpers.R` (shared settings, predictor lists, helpers).
- `results/`: results of the development analysis (train January–April 2025, validation May–June 2025).
- `results_test/`: results of the test evaluation (train January–June 2025, test July–September 2025).
  These are the main results of the report.
- `run_test_evaluation.sh`: runs the whole test evaluation.
- `FROZEN_PLAN.md`: the analysis choices written down on 2026-12-01, before the test period was used, with an
  addendum for the two analyses that were added to the test evaluation afterwards.
- `data/`: intermediate files (git-ignored; rebuilt by scripts 01–02).

The scripts read `data/processed/closed10/`, `config/`, `scripts/weather_decoder.R` and
`proposal/scripts/metrics.R`. All commands run from the project root. Software versions are listed in the
top-level `README.md`.

## Design in brief

- **Outcome**: arrival at least 15 minutes late (`ArrDel15`), flights between 10 U.S. hub airports.
- **Prediction time** h ∈ {12 h, 6 h, 4 h, 2 h, 1 h, 30 min}; cutoff c = scheduled departure − h. Every
  time-dependent predictor (weather, history rates, rotation) is recomputed at c.
- **Information sets**: C (clean: schedule, history, weather at the cutoff, rotation), C without rotation,
  W (weather at departure time), WO (W plus departure delay and taxi-out time). In file names, `_rot` means
  with rotation predictors and `_base` means without.
- **Rotation predictors**: follow the tail number back at most 8 legs or 36 hours along connected legs, using
  every flight that touches one of the 10 airports; take the latest state known at c and project the delay
  forward (minimum turnaround 30 minutes).
- **Population**: `regular` (main) = flights without a recorded aircraft swap; `all_flights` = sensitivity,
  validation only.
- **Models**: logistic regression (no penalty; scheduled hours as natural splines) and random forest
  (500 trees, mtry 3, min.node.size 300, seed 924).
- **Uncertainty**: paired day-block bootstrap, 1000 replicates, 1-day and 7-day blocks.

## Development analysis (validation period)

```bash
# 1. Inputs, predictors at each prediction time, flight lists
Rscript final/R/01_build_inputs.R
for h in 720 360 240 120 60 30; do Rscript final/R/02_features_by_horizon.R $h; done
Rscript final/R/03_fit_by_horizon.R keep

# 2. Clean models with and without rotation at every prediction time
for pop in regular all_flights; do
  for h in 720 360 240 120 60 30; do Rscript final/R/03_fit_by_horizon.R $h $pop; done
  Rscript final/R/04_evaluate_horizons.R 1000 $pop
done
Rscript final/R/05_compare_populations.R

# 3. Six information sets at 2 h, intervals, random forest recalibration
SETS="C_base W_base WO_base C_rot W_rot WO_rot"
for s in $SETS; do Rscript final/R/06_leakage_with_rotation.R fit $s; done
Rscript final/R/06_leakage_with_rotation.R eval
Rscript final/R/07_bootstrap_brier_blocks.R boot 1
Rscript final/R/07_bootstrap_brier_blocks.R boot 7
Rscript final/R/07_bootstrap_brier_blocks.R report
for s in $SETS; do Rscript final/R/08_rf_recalibration.R fit $s; done
Rscript final/R/08_rf_recalibration.R report

# 4. Grouped ablation at 2 h
for v in drop_schedule drop_history drop_weather only_schedule only_history only_weather only_rotation; do
  Rscript final/R/09_grouped_ablation.R fit $v; done
Rscript final/R/09_grouped_ablation.R report

# 5. Leakage gain at every prediction time, and the 2 h figure
Rscript final/R/11_leakage_by_horizon.R build
for h in 720 360 240 120 60 30; do Rscript final/R/11_leakage_by_horizon.R fit $h $SETS; done
for h in 720 360 240 120 60 30; do for b in 1 7; do Rscript final/R/11_leakage_by_horizon.R boot $b $h; done; done
Rscript final/R/11_leakage_by_horizon.R report
Rscript final/R/10_fig_main_leakage.R

# 6. Robustness: origin airports, reporting delays, audit checks
Rscript final/R/12_airport_heterogeneity.R
for L in 15,15 30,30 60,60 60,0 0,60; do Rscript final/R/02_features_by_horizon.R 120 lag=$L; done
for s in L0 L15 L30 L60 wx60 bts60; do Rscript final/R/13_reporting_lag.R fit $s; done
Rscript final/R/13_reporting_lag.R boot 1 1000
Rscript final/R/13_reporting_lag.R report
Rscript final/R/90_audit_checks.R
```

Results are written to `results/regular/` (main) and `results/all_flights/` (sensitivity). Each results
folder has a summary file ending in `_results.md` with the tables behind the report.

## Test evaluation

The same scripts run in a test mode, switched on by three environment variables (`R/final_helpers.R`):
models are refitted on January–June 2025 and evaluated once on July–September 2025 (116,029 flights).

```bash
bash final/run_test_evaluation.sh        # about one and a half hours on a laptop
```

Results are written to `results_test/regular/`: `leakage_horizon/` (AP, Brier score and leakage gains at
every prediction time, with and without rotation), `leakage_rotation/` (2 h figure and the origin-airport
analysis), `ablation/`, and `reporting_lag/`. `results_test/validation_vs_test.md` puts the validation and
test results side by side (`R/15_compare_validation_test.R`). Test-mode intermediate files go to
`data/test/` (git-ignored).

## Report

```bash
quarto render final/Report.qmd
```

The table in the top-level `README.md` lists the script and the saved output behind each figure and table.
