# Frozen plan for the test-set evaluation

Written on 2026-12-01, before any model was fitted on, or scored against, the test period (July–September 2025).
Until this date the test period was not used for any modelling decision.

## What is frozen

Everything is taken unchanged from the development analysis (train January–April 2025, validation May–June 2025).

| Item | Frozen choice |
|---|---|
| Outcome | `ArrDel15` (arrival at least 15 minutes late) |
| Flights | Completed, non-diverted flights between the 10 hub airports; complete predictors at all six prediction times; all leaked variables available; regular rotations only (`final_helpers.R`, `03_fit_by_horizon.R keep`) |
| Prediction times | 12 h, 6 h, 4 h, 2 h (main), 1 h, 30 min before scheduled departure |
| Information sets | C (clean, with rotation; main), C without rotation, W (weather at departure time), WO (W + `DepDelay`, `TaxiOut`), each with and without rotation |
| Predictors | Schedule 9, history 20, weather 16, rotation 6 (`final_helpers.R`) |
| Models | Unpenalized logistic regression (hours as natural splines, df 5); random forest (`ranger`, 500 trees, `mtry` 3, `min.node.size` 300, seed 924) |
| RF recalibration | Platt scaling fitted on training out-of-bag predictions (reported for Brier only; AP is unchanged) |
| Metrics | Average precision (main); Brier score |
| Estimand | Leakage gain = metric(leaky) − metric(clean), on the same flights; change = gain with rotation − gain without rotation |
| Uncertainty | Paired day-block bootstrap, 1,000 replicates, 1-day blocks (main) and 7-day circular blocks; seeds 30000 + 1000·(block − 1) + b |

## What changes for the test evaluation

1. **Training data.** Models are refitted on all development data (January–June 2025), with the settings above. No setting is re-tuned.
2. **Evaluation data.** July–September 2025, evaluated once.
3. **Imputation values** (training means and medians for the few structurally missing rates) are recomputed on January–June.
4. **Unseen carrier.** One regional carrier (code OH) has 8 eligible test flights and none in the training data, so the fitted models cannot score them. These 8 flights are dropped. This rule was set before any test outcome was used.

Sample: 227,142 training flights (the same flights as training + validation in the development analysis) and 116,029 test flights.

## Analyses run on the test set

1. Leakage gain at every prediction time, with and without rotation (`11_leakage_by_horizon.R`): Part 1, Part 2a and Part 2b of the presentation, AP and Brier.
2. Grouped ablation of the clean predictors at 2 h (`14_test_ablation.R`).

Not rerun on the test set: reporting-delay sensitivity, airport breakdown, all-flights sensitivity. These stay validation-only and are labelled as such.

## Rules after this point

- Test results are reported as they are, next to the validation results, whether or not they agree.
- No analysis choice is changed because of a test result. A change made for another reason (for example presentation feedback) is reported as a post-hoc change, with the frozen result kept.

## How to run

`bash final/run_test_evaluation.sh` from the project root. Test-mode files go to `final/data/test/` (git-ignored) and `final/results_test/`.

## Addendum, 2026-12-04 (after the test evaluation of 2026-12-01)

Two robustness analyses were added to the test evaluation after this plan was written, so that the report can show them for the same period as the main results: the airport breakdown (`12_airport_heterogeneity.R`, from the saved 2 h test predictions, nothing refitted) and the reporting-delay sensitivity (`13_reporting_lag.R`, same models and settings as above, clean predictors rebuilt with the delay). Both follow the scripts written for the validation period, without any change of method. No choice in the plan above was changed, and no result of 2026-12-01 was recomputed. Because they were not in the plan, the report labels them as added afterwards. The all-flights sensitivity stays validation-only.
