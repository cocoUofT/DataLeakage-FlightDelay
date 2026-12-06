# Final study, step 13: reporting-lag sensitivity for the main clean model (with rotation) at 2 h.
#   The main analysis assumes weather reports and BTS flight records are usable as soon as they happen.
#   Here the clean predictors are rebuilt as if a METAR report became usable only <wx> minutes after its valid
#   time and a BTS departure / arrival only <bts> minutes after it happened (02_features_by_horizon.R lag=wx,bts):
#   weather, history, same-day, recent, network AND rotation features shift; schedule predictors do not.
#   For each scenario three sets are refit with the same settings as step 06 (LR with hour splines; RF mtry 3,
#   min.node.size 300, 500 trees, seed 924), all with rotation:
#     C   the lagged clean predictors
#     W   C with the clean weather replaced by the weather at departure time (leaked, as in step 06)
#     WO  W + DepDelay and TaxiOut
#   The leaky models share the lagged clean predictors, so each leakage gain measures only the leaked
#   variables under that lag. Scenario L0 reproduces step 06 (C_rot, W_rot, WO_rot) exactly.
#   Same flights as every other analysis (regular population, 80,460 validation flights). A few flights
#   (at most 95 of 227,142) have no complete METAR within 120 min of c - wx; their missing weather values are
#   set to the training median, so that the sample does not change.
#   Contrasts: AP(C_L) - AP(C_0), AP(W_L) - AP(C_L), AP(WO_L) - AP(C_L); paired 1-day block bootstrap
#   (1000 reps, seeds 30000 + b as in step 06), 95% CIs.
# Input : final/data/leakage_rotation_h120.rds (step 06), final/data/features_h120.rds,
#         final/data/lag/features_h120_lag<wx>_<bts>.rds (step 02 with lag=), step 06 predictions
# Output: final/results/regular/reporting_lag/ (bootstrap replicates in final/data/lag/, git-ignored)
# Run from the project root:
#   for L in 15,15 30,30 60,60 60,0 0,60; do Rscript final/R/02_features_by_horizon.R 120 lag=$L; done
#   Rscript final/R/13_reporting_lag.R fit <scenario> [set] # one scenario per run: L0 L15 L30 L60 wx60 bts60; optional set C W WO
#   Rscript final/R/13_reporting_lag.R boot <first> <last> # bootstrap replicates, in chunks (e.g. 1 250, 251 500, ...)
#   Rscript final/R/13_reporting_lag.R report [B]          # B = 1000
suppressPackageStartupMessages({ library(dplyr); library(tidyr); library(readr); library(splines); library(ranger) })
source("final/R/final_helpers.R")
args <- commandArgs(trailingOnly = TRUE)
H <- 120L; POP <- "regular"
OUT <- file.path(pop_dir(POP), "reporting_lag"); PRED <- file.path(OUT, "preds")
PRED06 <- file.path(pop_dir(POP), "leakage_rotation", "preds")
# Reference sample and reference predictions without a lag: step 06 in the development analysis; in test mode
# (final_helpers.R) the step-11 data and predictions at 2 h, which hold the same sets for the test evaluation.
TEST_MODE <- EVAL_SPLIT == "test"
REF_FILE <- if (TEST_MODE) file.path(FINAL_DATA, "leak_horizon", "data_h120.rds") else file.path(FINAL_DATA, "leakage_rotation_h120.rds")
dir.create(PRED, recursive = TRUE, showWarnings = FALSE)
SCEN <- tibble(scenario = c("L0", "L15", "L30", "L60", "wx60", "bts60"),
               wx = c(0, 15, 30, 60, 60, 0), bts = c(0, 15, 30, 60, 0, 60))
SETS <- c("C", "W", "WO"); OPS <- c("DepDelay", "TaxiOut")
feat_file <- function(s) {
  r <- SCEN[SCEN$scenario == s, ]
  if (r$wx == 0 && r$bts == 0) file.path(FINAL_DATA, sprintf("features_h%03d.rds", H)) else
    file.path(FINAL_DATA, "lag", sprintf("features_h%03d_lag%d_%d.rds", H, r$wx, r$bts))
}

# same preparation as build_data() in 06, with the clean time-dependent columns taken from the scenario file
prepare <- function(s) {
  study <- readRDS(file.path(FINAL_DATA, "study.rds"))
  f <- readRDS(feat_file(s))
  d <- study %>% select(flight_id, FlightDate, split, ArrDel15, all_of(SCHEDULE_VARS)) %>%
    inner_join(f, by = "flight_id") %>%
    mutate(sd_origin_none = as.integer(sd_origin_n == 0), sd_origin_n_log = log1p(sd_origin_n),
           rc_dest_3h_none = as.integer(rc_dest_3h_n == 0), rc_dest_3h_n_log = log1p(rc_dest_3h_n))
  tr <- d$split == "train"
  for (v in c("sd_origin_dep15_rate", "rc_dest_3h_rate")) d[[v]][is.na(d[[v]])] <- mean(d[[v]][tr], na.rm = TRUE)
  d$rot_turn_sched[is.na(d$rot_turn_sched)] <- median(d$rot_turn_sched[tr], na.rm = TRUE)
  ref <- readRDS(REF_FILE)       # the reference sample (the same flights as every other analysis)
  d <- d[match(ref$flight_id, d$flight_id), ]
  stopifnot(!anyNA(d$flight_id), identical(d$split, ref$split))
  vars <- predictors_final(TRUE); tr <- d$split == "train"
  n_inc <- sum(!complete.cases(d[, vars]))
  for (v in WEATHER_COLS) d[[v]][is.na(d[[v]])] <- median(d[[v]][tr], na.rm = TRUE)
  stopifnot(complete.cases(d[, vars]))
  message(s, ": ", nrow(d), " flights; ", n_inc, " with missing weather set to the training median")
  attr(d, "n_imputed") <- n_inc
  d
}

if (args[1] == "fit") {
  s <- args[2]; stopifnot(s %in% SCEN$scenario)
  d <- prepare(s); ref <- readRDS(REF_FILE)
  sets <- if (length(args) >= 3) args[3] else SETS; stopifnot(sets %in% SETS)   # optional: one set per run
  t0 <- Sys.time()
  for (set in sets) {
    dd <- d; vars <- predictors_final(TRUE)
    if (set %in% c("W", "WO")) {        # leaked weather at departure time, as as_condition() in step 06
      dd[paste0("o_", WEATHER_VARS)] <- ref[paste0("wo_", WEATHER_VARS)]
      dd[paste0("d_", WEATHER_VARS)] <- ref[paste0("wd_", WEATHER_VARS)]
    }
    if (set == "WO") { dd[OPS] <- ref[OPS]; vars <- c(vars, OPS) }
    tr <- dd[dd$split == "train", ]; va <- dd[dd$split == EVAL_SPLIT, ]
    save_pred <- function(model, p) saveRDS(data.frame(flight_id = va$flight_id, model = model, set = set, scenario = s, p = as.numeric(p)),
                                            file.path(PRED, sprintf("%s_%s_%s.rds", model, set, s)))
    terms <- ifelse(vars %in% c("dep_hour", "arr_hour"), paste0("ns(", vars, ", df = 5)"), vars)
    fit <- glm(as.formula(paste("ArrDel15 ~", paste(terms, collapse = " + "))), data = tr, family = binomial())
    save_pred("lr", predict(fit, newdata = va, type = "response")); rm(fit)
    trf <- tr[, c("ArrDel15", vars)]; trf$ArrDel15 <- factor(trf$ArrDel15, levels = c(0, 1))
    rf <- ranger(dependent.variable.name = "ArrDel15", data = trf, probability = TRUE, num.trees = 500,
                 mtry = 3, min.node.size = 300, respect.unordered.factors = "order", num.threads = 4, seed = 924)
    save_pred("rf", predict(rf, data = va[, vars])$predictions[, "1"]); rm(rf)
  }
  saveRDS(attr(d, "n_imputed"), file.path(PRED, sprintf("n_imputed_%s.rds", s)))
  message(s, " ", paste(sets, collapse = " "), ": train ", sum(d$split == "train"), ", ", EVAL_SPLIT, " ", sum(d$split == EVAL_SPLIT), ", ",
          round(difftime(Sys.time(), t0, units = "secs")), " s")
  quit(save = "no")
}

# ---- evaluation ----
suppressPackageStartupMessages(library(parallel))
source("proposal/scripts/metrics.R")
va <- readRDS(REF_FILE) %>% filter(split == EVAL_SPLIT) %>%
  select(flight_id, FlightDate, ArrDel15)
p13 <- bind_rows(lapply(list.files(PRED, pattern = "^(lr|rf)_.*\\.rds$", full.names = TRUE), readRDS)) %>%
  mutate(key = paste(model, set, scenario, sep = "|"))
p06 <- if (TEST_MODE) bind_rows(lapply(SETS, function(st) {
    p <- readRDS(file.path(FINAL_DATA, "leak_horizon", sprintf("pred_h120_%s_rot.rds", st)))
    bind_rows(tibble(flight_id = p$flight_id, key = paste("lr", st, "step06", sep = "|"), p = p$lr),
              tibble(flight_id = p$flight_id, key = paste("rf", st, "step06", sep = "|"), p = p$rf)) })) else
  bind_rows(lapply(file.path(PRED06, paste0(rep(c("lr", "rf"), 3), "_", rep(c("C_rot", "W_rot", "WO_rot"), each = 2), ".rds")), readRDS)) %>%
  mutate(key = paste(model, sub("_rot", "", set), "step06", sep = "|"))
wide <- bind_rows(p13 %>% select(flight_id, key, p), p06 %>% select(flight_id, key, p)) %>%
  pivot_wider(names_from = key, values_from = p) %>% inner_join(va, by = "flight_id") %>% arrange(FlightDate)
grid <- expand_grid(model = c("lr", "rf"), set = SETS, scenario = SCEN$scenario)
keys <- paste(grid$model, grid$set, grid$scenario, sep = "|")
stopifnot(all(keys %in% names(wide)), nrow(wide) == nrow(va), !anyNA(wide[keys]))
# L0 must reproduce step 06
for (m in c("lr", "rf")) for (st in SETS)
  stopifnot(max(abs(wide[[paste(m, st, "L0", sep = "|")]] - wide[[paste(m, st, "step06", sep = "|")]])) < 1e-8)
yv <- wide$ArrDel15; P <- as.matrix(wide[keys])
ap_vec <- function(idx) vapply(keys, function(k) average_precision(yv[idx], P[idx, k]), 0)
contr <- expand_grid(model = c("lr", "rf"), scenario = SCEN$scenario)
k_of <- function(set, scen = contr$scenario) paste(contr$model, set, scen, sep = "|")
stats <- function(a) {
  c_l <- a[k_of("C")]
  c(c_l, c_l - a[k_of("C", "L0")], a[k_of("W")] - c_l, a[k_of("WO")] - c_l)
}
days <- sort(unique(wide$FlightDate)); day_idx <- split(seq_along(yv), factor(wide$FlightDate, levels = days))
boot_file <- function(a, b) file.path(FINAL_DATA, "lag", sprintf("boot_lag_%04d_%04d.rds", a, b))

if (args[1] == "boot") {
  a <- as.integer(args[2]); b2 <- as.integer(args[3]); t0 <- Sys.time()
  reps <- do.call(rbind, mclapply(a:b2, function(b) {
    set.seed(30000 + b); stats(ap_vec(unlist(day_idx[sample(seq_along(days), length(days), replace = TRUE)], use.names = FALSE)))
  }, mc.cores = 4))
  saveRDS(reps, boot_file(a, b2))
  message("bootstrap reps ", a, "-", b2, " in ", round(difftime(Sys.time(), t0, units = "secs")), " s")
  quit(save = "no")
}

# ---- report ----
B <- if (length(args) >= 2) as.integer(args[2]) else 1000L
bf <- list.files(file.path(FINAL_DATA, "lag"), pattern = "^boot_lag_.*\\.rds$", full.names = TRUE)
reps <- do.call(rbind, lapply(bf, readRDS)); stopifnot(nrow(reps) == B)
nc <- nrow(contr); pt <- stats(ap_vec(seq_along(yv)))
lo <- apply(reps, 2, quantile, .025); hi <- apply(reps, 2, quantile, .975)
blk <- function(j, nm) setNames(tibble(pt[(j - 1) * nc + 1:nc], lo[(j - 1) * nc + 1:nc], hi[(j - 1) * nc + 1:nc]),
                                paste0(nm, c("", "_lo", "_hi")))
res <- bind_cols(contr %>% left_join(SCEN, by = "scenario"), blk(1, "ap_clean"), blk(2, "ap_change"), blk(3, "gain_W"), blk(4, "gain_WO"))
write_csv(res, file.path(OUT, "lag_results.csv"))

n_imp <- sapply(SCEN$scenario, function(s) readRDS(file.path(PRED, sprintf("n_imputed_%s.rds", s))))
lab <- with(SCEN, ifelse(scenario == "L0", "0 / 0 (main analysis)", paste0(wx, " / ", bts,
            ifelse(scenario == "wx60", " (weather only)", ifelse(scenario == "bts60", " (BTS only)", "")))))
f3 <- function(x) sprintf("%.3f", x); fs <- function(x, d = 3) sprintf(paste0("%+.", d, "f"), x)
ci <- function(v, l, h, d = 3) paste0(fs(v, d), " [", fs(l, d), ", ", fs(h, d), "]")
row_of <- function(m, s) res[res$model == m & res$scenario == s, ]
tab <- function(title, f) c(paste0("## ", title), "", "| Lag (min): weather / BTS | Logistic regression | Random forest |", "|---|---|---|",
  sapply(seq_len(nrow(SCEN)), function(i) paste0("| ", lab[i], " | ", f(row_of("lr", SCEN$scenario[i])), " | ", f(row_of("rf", SCEN$scenario[i])), " |")), "")
md <- c(sprintf("# Reporting-lag sensitivity (with rotation, 2 h, regular rotations, %s)", EVAL_LABEL), "",
  sprintf("n = %s evaluation flights (delay rate %s), identical in every row. Clean predictors (weather, history, network, rotation) rebuilt with the lag; C, W and WO refit with the step-06 settings on the lagged clean predictors (W and WO add only the leaked variables). Flights with missing lagged weather (training + validation, set to the training median): %s. Paired 1-day block bootstrap, %d reps.",
          format(nrow(wide), big.mark = ","), f3(mean(yv)), paste(paste0(SCEN$scenario, " ", n_imp), collapse = ", "), B), "",
  tab("Table L1. AP of the clean model, and AP(C_L) − AP(C_0) [95% CI]",
      function(r) if (r$scenario == "L0") f3(r$ap_clean) else paste0(f3(r$ap_clean), " (", ci(r$ap_change, r$ap_change_lo, r$ap_change_hi, 4), ")")),
  tab("Table L2. Weather leakage gain AP(W_L) − AP(C_L) [95% CI]", function(r) ci(r$gain_W, r$gain_W_lo, r$gain_W_hi)),
  tab("Table L3. Weather + operational leakage gain AP(WO_L) − AP(C_L) [95% CI]", function(r) ci(r$gain_WO, r$gain_WO_lo, r$gain_WO_hi)))
writeLines(md, file.path(OUT, "lag_results.md")); cat(md, sep = "\n")
