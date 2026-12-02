# Final study, step 15: validation results next to the frozen test results (final/FROZEN_PLAN.md).
#   Reads the saved result files of both modes; fits nothing.
#   validation: train Jan-Apr 2025, evaluate May-Jun 2025   (final/results/regular/)
#   test      : train Jan-Jun 2025, evaluate Jul-Sep 2025   (final/results_test/regular/)
# Output: final/results_test/validation_vs_test.md, final/results_test/validation_vs_test.csv
# Run from the project root (no environment variables):  Rscript final/R/15_compare_validation_test.R
suppressPackageStartupMessages({ library(dplyr); library(tidyr); library(readr) })
source("final/R/final_helpers.R")
DIRS <- c(validation = "final/results/regular", test = "final/results_test/regular")
rd <- function(f) bind_rows(lapply(names(DIRS), function(s) read_csv(file.path(DIRS[[s]], f), show_col_types = FALSE) %>% mutate(sample = s)))
ct <- rd("leakage_horizon/contrasts.csv") %>% filter(block_days == 1)
mt <- rd("leakage_horizon/metrics.csv")
ab <- rd("ablation/ablation_contrasts.csv") %>% filter(metric == "AP", block_days == 1)
write_csv(ct %>% select(sample, metric, model, leak, baseline, horizon, estimate, lo, hi), "final/results_test/validation_vs_test.csv")
ML <- c(lr = "LR", rf = "RF", rfcal = "RF (Platt)")
fmt <- function(x, d) sprintf(paste0("%+.", d, "f"), x)
cell <- function(s, me, mo, l, b, h, d = 3) { r <- ct[ct$sample == s & ct$metric == me & ct$model == mo & ct$leak == l & ct$baseline == b & ct$horizon == h, ]
  stopifnot(nrow(r) == 1); paste0(fmt(r$estimate, d), " [", fmt(r$lo, d), ", ", fmt(r$hi, d), "]") }
m <- function(s, col, mo, set, h, d = 3) sprintf(paste0("%.", d, "f"), mt[[col]][mt$sample == s & mt$model == mo & mt$set == set & mt$horizon == h])
both <- function(f) paste(f("validation"), f("test"), sep = " | ")
gain_tab <- function(title, me, l, b, models, d = 3) c(paste0("### ", title), "", "| Time | Model | Validation | Test |", "|---|---|---|---|",
  unlist(lapply(HORIZONS, function(h) sapply(models, function(mo)
    paste0("| ", horizon_label(h), " | ", ML[[mo]], " | ", both(function(s) cell(s, me, mo, l, b, h, d)), " |")))), "")
md <- c("# Validation and test results side by side", "",
  "Validation: train January–April 2025, evaluate May–June 2025 (80,460 flights, 26.7% delayed).",
  "Test: the frozen pipeline refitted on January–June 2025 and evaluated once on July–September 2025 (116,029 flights, 24.5% delayed). See `final/FROZEN_PLAN.md`.",
  "Intervals: 95%, paired 1-day block bootstrap, 1,000 replicates. Gain = leaky − clean.", "",
  "## 1. AP of each information set at 2 h", "", "| Set | Model | Validation | Test |", "|---|---|---|---|",
  unlist(lapply(c("C_rot", "W_rot", "WO_rot", "C_base", "W_base", "WO_base"), function(st) sapply(c("lr", "rf"), function(mo)
    paste0("| ", st, " | ", ML[[mo]], " | ", both(function(s) m(s, "AP", mo, st, 120)), " |")))), "",
  "## 2. Main result (Part 1): AP leakage gain at 2 h, clean model with rotation", "",
  "| Leak | Model | Validation | Test |", "|---|---|---|---|",
  unlist(lapply(c("W", "WO"), function(l) sapply(c("lr", "rf"), function(mo)
    paste0("| ", l, " − C | ", ML[[mo]], " | ", both(function(s) cell(s, "AP", mo, l, "rot", 120)), " |")))), "",
  "## 3. Prediction time (Part 2a): AP leakage gain, clean model with rotation", "",
  gain_tab("Weather + operational leak, WO − C", "AP", "WO", "rot", c("lr", "rf")),
  gain_tab("Weather leak, W − C", "AP", "W", "rot", c("lr", "rf")),
  "## 4. Clean model (Part 2b): AP leakage gain against the clean model without rotation, and the change when rotation is added", "",
  gain_tab("WO − C, clean model without rotation", "AP", "WO", "base", c("lr", "rf")),
  gain_tab("WO − C: change (with rotation − without rotation)", "AP", "WO", "change", c("lr", "rf")),
  gain_tab("W − C: change (with rotation − without rotation)", "AP", "W", "change", c("lr", "rf")),
  "## 5. Brier score at 2 h (negative gain = leaky model better)", "",
  "| Quantity | Model | Validation | Test |", "|---|---|---|---|",
  unlist(lapply(c("lr", "rf", "rfcal"), function(mo) c(
    paste0("| Brier, clean with rotation | ", ML[[mo]], " | ", both(function(s) m(s, "Brier", mo, "C_rot", 120, 4)), " |"),
    paste0("| W − C, with rotation | ", ML[[mo]], " | ", both(function(s) cell(s, "Brier", mo, "W", "rot", 120, 4)), " |"),
    paste0("| WO − C, without rotation | ", ML[[mo]], " | ", both(function(s) cell(s, "Brier", mo, "WO", "base", 120)), " |"),
    paste0("| WO − C, with rotation | ", ML[[mo]], " | ", both(function(s) cell(s, "Brier", mo, "WO", "rot", 120)), " |"),
    paste0("| WO − C, change | ", ML[[mo]], " | ", both(function(s) cell(s, "Brier", mo, "WO", "change", 120)), " |")))), "",
  "## 6. Grouped ablation at 2 h: AP lost when a group is removed from the clean model with rotation", "",
  "| Group | Model | Validation | Test |", "|---|---|---|---|",
  unlist(lapply(c("rotation", "history", "weather", "schedule"), function(g) sapply(c("lr", "rf"), function(mo) {
    f <- function(s) { r <- ab[ab$sample == s & ab$model == mo & ab$group == g, ]; paste0(fmt(r$loss, 3), " [", fmt(r$lo, 3), ", ", fmt(r$hi, 3), "]") }
    paste0("| ", g, " | ", ML[[mo]], " | ", both(f), " |") }))))
writeLines(md, "final/results_test/validation_vs_test.md"); cat(md, sep = "\n")
