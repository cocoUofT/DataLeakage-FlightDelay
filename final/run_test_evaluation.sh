#!/usr/bin/env bash
# Frozen test-set evaluation (final/FROZEN_PLAN.md). Run from the project root. The same scripts as the
# development analysis, switched to test mode by three environment variables (final/R/final_helpers.R):
# train Jan-Jun 2025, evaluate once on Jul-Sep 2025. About one and a half hours on a laptop.
set -euo pipefail
export FINAL_EVAL_SPLIT=test FINAL_DATA_DIR=final/data/test FINAL_RES_DIR=final/results_test
H="720 360 240 120 60 30"
Rscript final/R/01_build_inputs.R
for h in $H; do Rscript final/R/02_features_by_horizon.R $h; done
Rscript final/R/03_fit_by_horizon.R keep
Rscript final/R/11_leakage_by_horizon.R build
for h in $H; do Rscript final/R/11_leakage_by_horizon.R fit $h C_base W_base WO_base C_rot W_rot WO_rot; done
for h in $H; do for b in 1 7; do Rscript final/R/11_leakage_by_horizon.R boot $b $h; done; done
Rscript final/R/11_leakage_by_horizon.R report
Rscript final/R/10_fig_main_leakage.R
for v in drop_schedule drop_history drop_weather only_schedule only_history only_weather only_rotation; do
  Rscript final/R/14_test_ablation.R fit $v; done
Rscript final/R/14_test_ablation.R report
# added on 2026-12-04, after the frozen plan (see the addendum in final/FROZEN_PLAN.md)
Rscript final/R/12_airport_heterogeneity.R
for L in 15,15 30,30 60,60 60,0 0,60; do Rscript final/R/02_features_by_horizon.R 120 lag=$L; done
for s in L0 L15 L30 L60 wx60 bts60; do Rscript final/R/13_reporting_lag.R fit $s; done
Rscript final/R/13_reporting_lag.R boot 1 1000
Rscript final/R/13_reporting_lag.R report
unset FINAL_EVAL_SPLIT FINAL_DATA_DIR FINAL_RES_DIR
Rscript final/R/15_compare_validation_test.R
