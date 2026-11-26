# Final study, step 8: recalibrate the random forest (2 h, regular rotations), six leakage sets of step 6.
#   The RF probabilities are too conservative (validation calibration slope about 1.45-1.50, 04_evaluate_horizons.R),
#   which hurts its Brier score but not its AP (ranking). Recalibration maps each RF score to a probability using
#   TRAINING data only, so the validation set stays an honest evaluation:
#     1. refit the step-6 RF (same data, settings and seed) and take its out-of-bag (OOB) training predictions;
#     2. Platt scaling: logistic regression of ArrDel15 on logit(OOB p) in the training data;
#        isotonic regression (monotone step function) on the same OOB predictions, as a check;
#     3. apply both maps to the RF validation predictions.
#   Platt is monotone, so AP is unchanged; isotonic creates ties, so its AP can move slightly.
#   Then: Brier, calibration-in-the-large and slope per set, Brier leakage contrasts with calibrated RF
#   (1-day and 7-day block bootstrap, 1000 reps, same draws as step 7), and a reliability figure.
# Output: final/results/regular/leakage_rotation/{rf_recalibration.csv, rf_recal_contrasts.csv,
#         fig_rf_recalibration.png, rf_recalibration_results.md}; calibrated predictions in final/data/rf_cal/ (git-ignored)
# Run from the project root:
#   Rscript final/R/08_rf_recalibration.R fit <set>    # one set per run: C_base W_base WO_base C_rot W_rot WO_rot
#   Rscript final/R/08_rf_recalibration.R report [B]
suppressPackageStartupMessages({ library(dplyr); library(tidyr); library(readr); library(ranger) })
source("final/R/final_helpers.R")
source("proposal/scripts/metrics.R")
args <- commandArgs(trailingOnly = TRUE)
POP <- "regular"
OUT <- file.path(pop_dir(POP), "leakage_rotation"); PRED <- file.path(OUT, "preds")
CAL <- file.path(FINAL_DATA, "rf_cal"); dir.create(CAL, showWarnings = FALSE)
DATA_FILE <- file.path(FINAL_DATA, "leakage_rotation_h120.rds")
OPS <- c("DepDelay", "TaxiOut")
SETS <- c("C_base", "W_base", "WO_base", "C_rot", "W_rot", "WO_rot")
lg <- function(p) qlogis(pmin(pmax(p, 1e-4), 1 - 1e-4))

# same condition swap and predictor sets as 06_leakage_with_rotation.R
as_condition <- function(d, cond) {
  if (cond %in% c("W", "WO")) {
    d[paste0("o_", WEATHER_VARS)] <- d[paste0("wo_", WEATHER_VARS)]
    d[paste0("d_", WEATHER_VARS)] <- d[paste0("wd_", WEATHER_VARS)]
  }
  d
}
set_vars <- function(s) c(predictors_final(grepl("_rot$", s)), if (sub("_.*", "", s) == "WO") OPS)

if (args[1] == "fit") {
  s <- args[2]; stopifnot(s %in% SETS)
  d <- as_condition(readRDS(DATA_FILE), sub("_.*", "", s)); vars <- set_vars(s)
  tr <- d[d$split == "train", ]; va <- d[d$split == "validation", ]
  t0 <- Sys.time()
  trf <- tr[, c("ArrDel15", vars)]; trf$ArrDel15 <- factor(trf$ArrDel15, levels = c(0, 1))
  rf <- ranger(dependent.variable.name = "ArrDel15", data = trf, probability = TRUE, num.trees = 500,
               mtry = 3, min.node.size = 300, respect.unordered.factors = "order", num.threads = 4, seed = 924)
  p_oob <- rf$predictions[, "1"]; p_va <- predict(rf, data = va[, vars])$predictions[, "1"]
  rm(rf); stopifnot(!anyNA(p_oob))
  # sanity check: the refit reproduces step 6's saved validation predictions
  old <- readRDS(file.path(PRED, sprintf("rf_%s.rds", s)))
  dev <- max(abs(p_va - old$p[match(va$flight_id, old$flight_id)]))
  # Platt scaling and isotonic regression, fitted on training OOB predictions only
  platt <- glm(tr$ArrDel15 ~ lg(p_oob), family = binomial())
  ab <- unname(coef(platt))
  iso <- isoreg(p_oob, tr$ArrDel15)
  iso_f <- approxfun(sort(p_oob), iso$yf, method = "constant", rule = 2, ties = "ordered")   # step function
  out <- data.frame(flight_id = va$flight_id, set = s, p_raw = p_va,
                    p_platt = plogis(ab[1] + ab[2] * lg(p_va)), p_iso = pmin(pmax(iso_f(p_va), 1e-4), 1 - 1e-4))
  saveRDS(list(pred = out, platt = ab, oob_brier = mean((p_oob - tr$ArrDel15)^2), train_rate = mean(tr$ArrDel15),
               refit_max_abs_diff = dev), file.path(CAL, sprintf("rf_cal_%s.rds", s)))
  message(s, ": Platt a = ", round(ab[1], 3), ", b = ", round(ab[2], 3), "; refit vs step 6 max |diff| = ", signif(dev, 3),
          "; ", round(difftime(Sys.time(), t0, units = "secs")), " s")
  quit(save = "no")
}

# ---- report ----
suppressPackageStartupMessages({ library(ggplot2); library(parallel) })
B <- if (length(args) >= 2) as.integer(args[2]) else 1000L
d <- readRDS(DATA_FILE) %>% filter(split == "validation") %>% select(flight_id, FlightDate, ArrDel15)
cal <- lapply(SETS, function(s) readRDS(file.path(CAL, sprintf("rf_cal_%s.rds", s)))); names(cal) <- SETS
lr <- bind_rows(lapply(SETS, function(s) readRDS(file.path(PRED, sprintf("lr_%s.rds", s)))))
long <- bind_rows(
  lr %>% transmute(flight_id, set, version = "lr", p),
  bind_rows(lapply(cal, `[[`, "pred")) %>% pivot_longer(c(p_raw, p_platt, p_iso), names_to = "version", values_to = "p") %>%
    mutate(version = sub("p_", "rf_", version)))
wide <- long %>% mutate(key = paste(version, set, sep = "|")) %>% select(flight_id, key, p) %>%
  pivot_wider(names_from = key, values_from = p) %>% inner_join(d, by = "flight_id") %>% arrange(FlightDate)
VERS <- c("lr", "rf_raw", "rf_platt", "rf_iso")
VER_LABEL <- c(lr = "Logistic regression", rf_raw = "RF, raw", rf_platt = "RF, Platt-scaled", rf_iso = "RF, isotonic")
keys <- as.vector(outer(VERS, SETS, paste, sep = "|"))
stopifnot(all(keys %in% names(wide)), nrow(wide) == nrow(d), !anyNA(wide[keys]))
yv <- wide$ArrDel15; P <- as.matrix(wide[keys])

# per-set metrics
calib <- tibble(key = keys) %>% separate(key, c("version", "set"), sep = "\\|", remove = FALSE) %>% mutate(
  AP = vapply(keys, function(k) average_precision(yv, P[, k]), 0),
  Brier = vapply(keys, function(k) calculate_brier_score(yv, P[, k]), 0),
  mean_p = colMeans(P), citl = mean_p - mean(yv),
  slope = vapply(keys, function(k) unname(coef(glm(yv ~ lg(P[, k]), family = binomial()))[2]), 0)) %>% select(-key)
platt <- tibble(set = SETS, platt_a = sapply(cal, function(x) x$platt[1]), platt_b = sapply(cal, function(x) x$platt[2]),
                train_rate = sapply(cal, `[[`, "train_rate"), refit_max_abs_diff = sapply(cal, `[[`, "refit_max_abs_diff"))
write_csv(calib %>% left_join(platt, by = "set"), file.path(OUT, "rf_recalibration.csv"))

# Brier leakage contrasts (leaky - clean; negative = better) and change with rotation, 1-day and 7-day blocks
CV <- c("lr", "rf_raw", "rf_platt")
contr <- expand_grid(version = CV, leak = c("W", "WO"), baseline = c("base", "rot"))
chg <- expand_grid(version = CV, leak = c("W", "WO"))
brier_vec <- function(idx) setNames(vapply(keys, function(k) mean((P[idx, k] - yv[idx])^2), 0), keys)
contrast_values <- function(m) {
  g <- m[paste0(contr$version, "|", contr$leak, "_", contr$baseline)] - m[paste0(contr$version, "|C_", contr$baseline)]
  gk <- function(b) m[paste0(chg$version, "|", chg$leak, "_", b)] - m[paste0(chg$version, "|C_", b)]
  unname(c(g, gk("rot") - gk("base")))
}
days <- sort(unique(wide$FlightDate)); day_idx <- split(seq_along(yv), factor(wide$FlightDate, levels = days))
draw <- function(block) {
  if (block == 1) sel <- sample(seq_along(days), length(days), replace = TRUE) else {
    starts <- sample(seq_along(days), ceiling(length(days) / block), replace = TRUE)
    sel <- unlist(lapply(starts, function(s) ((s - 1 + 0:(block - 1)) %% length(days)) + 1))[seq_along(days)]
  }
  unlist(day_idx[sel], use.names = FALSE)
}
point <- contrast_values(brier_vec(seq_along(yv)))
tab <- bind_rows(contr %>% mutate(type = "gain"), chg %>% mutate(baseline = "rot - base", type = "change"))
res <- bind_rows(lapply(c(1L, 7L), function(block) {
  reps <- do.call(rbind, mclapply(seq_len(B), function(b) {
    set.seed(30000 + 1000 * (block - 1) + b); contrast_values(brier_vec(draw(block))) }, mc.cores = max(1, min(4, detectCores()))))
  tab %>% mutate(estimate = point, lo = apply(reps, 2, quantile, .025), hi = apply(reps, 2, quantile, .975), block_days = block)
})) %>% mutate(contrast = paste0(leak, " - C"), bootstrap_reps = B) %>%
  select(type, version, contrast, baseline, block_days, estimate, lo, hi, bootstrap_reps)
write_csv(res, file.path(OUT, "rf_recal_contrasts.csv"))

# reliability figure: decile bins, clean sets
bins <- bind_rows(lapply(as.vector(outer(c("lr", "rf_raw", "rf_platt"), c("C_base", "C_rot"), paste, sep = "|")), function(k)
  tibble(p = P[, k], y = yv) %>% mutate(bin = ntile(p, 10)) %>% group_by(bin) %>%
    summarise(mean_predicted = mean(p), observed_rate = mean(y), .groups = "drop") %>% mutate(key = k))) %>%
  separate(key, c("version", "set"), sep = "\\|") %>%
  mutate(version = factor(VER_LABEL[version], levels = VER_LABEL[c("lr", "rf_raw", "rf_platt")]),
         set = factor(ifelse(set == "C_base", "Clean predictors", "Clean + aircraft rotation"),
                      levels = c("Clean predictors", "Clean + aircraft rotation")))
p <- ggplot(bins, aes(mean_predicted, observed_rate, color = version)) +
  geom_abline(slope = 1, intercept = 0, color = "#8f8e88", linetype = "dashed") +
  geom_line(linewidth = 0.8) + geom_point(size = 2) + facet_wrap(~ set) +
  scale_color_manual(values = c("#1b5fa8", "#c8661e", "#2f8f5b")) + coord_equal(xlim = c(0, 1), ylim = c(0, 1)) +
  labs(x = "Mean predicted probability (decile bin)", y = "Observed delay rate", color = NULL,
       title = "Random forest calibration before and after Platt scaling",
       subtitle = sprintf("2 h before departure; regular-rotation flights, validation May–Jun 2025 (n = %s).\nPlatt map fitted on training out-of-bag predictions.",
                          format(nrow(wide), big.mark = ","))) +
  theme_minimal(base_size = 12) + theme(legend.position = "bottom", panel.grid.minor = element_blank())
ggsave(file.path(OUT, "fig_rf_recalibration.png"), p, width = 9.5, height = 5.4, dpi = 220, bg = "white")

f3 <- function(x) sprintf("%.3f", x); f4 <- function(x) sprintf("%.4f", x); s4 <- function(x) sprintf("%+.4f", x)
cell <- function(v, s, col) { r <- calib[calib$version == v & calib$set == s, ]; r[[col]] }
ci <- function(r) paste0(s4(r$estimate), " [", s4(r$lo), ", ", s4(r$hi), "]")
g <- function(ty, v, co, ba, bl) res[res$type == ty & res$version == v & res$contrast == co & res$baseline == ba & res$block_days == bl, ]
md <- c("# Random forest recalibration (2 h, regular rotations, validation May–Jun 2025)", "",
  sprintf("n = %s validation flights (delay rate %s; training delay rate %s). Calibration maps fitted on training OOB predictions of the refit step-6 RF (max |refit − step 6| = %s). Constant-prediction Brier %s.",
          format(nrow(wide), big.mark = ","), f3(mean(yv)), f3(platt$train_rate[1]), signif(max(platt$refit_max_abs_diff), 2), f3(mean((mean(yv) - yv)^2))), "",
  "## Brier score by set", "", paste0("| Version | ", paste(SETS, collapse = " | "), " |"), paste0("|", strrep("---|", length(SETS) + 1)),
  sapply(VERS, function(v) paste0("| ", VER_LABEL[[v]], " | ", paste(sapply(SETS, function(s) f4(cell(v, s, "Brier"))), collapse = " | "), " |")), "",
  "## Calibration slope (1 = ideal; > 1 = too conservative) and calibration-in-the-large (mean p − observed)", "",
  paste0("| Version | ", paste(SETS, collapse = " | "), " |"), paste0("|", strrep("---|", length(SETS) + 1)),
  sapply(VERS, function(v) paste0("| ", VER_LABEL[[v]], " | ",
    paste(sapply(SETS, function(s) paste0(sprintf("%.2f", cell(v, s, "slope")), " / ", sprintf("%+.3f", cell(v, s, "citl")))), collapse = " | "), " |")), "",
  "## AP by set (Platt is monotone, so AP is unchanged)", "", paste0("| Version | ", paste(SETS, collapse = " | "), " |"), paste0("|", strrep("---|", length(SETS) + 1)),
  sapply(VERS, function(v) paste0("| ", VER_LABEL[[v]], " | ", paste(sapply(SETS, function(s) f3(cell(v, s, "AP"))), collapse = " | "), " |")), "",
  "## Platt maps (fitted on training OOB): p = plogis(a + b * logit(p_rf))", "", "| Set | a | b |", "|---|---|---|",
  sprintf("| %s | %.3f | %.3f |", platt$set, platt$platt_a, platt$platt_b), "",
  sprintf("## Brier change, leaky − clean [95%% CI, %d reps] (negative = leaky set has the lower, better Brier)", B), "",
  "| Version | Contrast | Without rotation (1-day) | With rotation (1-day) | Change (1-day) | Change (7-day) |", "|---|---|---|---|---|---|",
  unlist(lapply(CV, function(v) sapply(c("W - C", "WO - C"), function(co) paste0("| ", VER_LABEL[[v]], " | ", co, " | ",
    ci(g("gain", v, co, "base", 1)), " | ", ci(g("gain", v, co, "rot", 1)), " | ", ci(g("change", v, co, "rot - base", 1)), " | ",
    ci(g("change", v, co, "rot - base", 7)), " |")))))
writeLines(md, file.path(OUT, "rf_recalibration_results.md")); cat(md, sep = "\n")
