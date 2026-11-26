# Final study, step 6: does the leakage gain change once the clean model knows the aircraft rotation?
#   Prediction time 2 h, regular-rotation population, train Jan-Apr / validation May-Jun 2025 (test untouched).
#   Six feature sets on the SAME flights:
#     C_base  / C_rot   clean predictors (midway clean set), without / with the rotation features
#     W_base  / W_rot   weather replaced by the latest METAR in (cutoff, scheduled departure] (midway W)
#     WO_base / WO_rot  W + DepDelay and TaxiOut (midway WO)
#   Models as in 03_fit_by_horizon.R: logistic regression (hours as splines) and random forest with the
#   clean settings tuned at 2 h (mtry 3, min.node.size 300, 500 trees), held fixed for every set.
#   Contrasts: W - C and WO - C within each baseline, and (gain with rotation) - (gain without rotation),
#   with 1-day block bootstrap 95% CIs.
# Output: final/results/regular/leakage_rotation/ (preds/ git-ignored with final/data intermediate)
# Run from the project root:
#   Rscript final/R/06_leakage_with_rotation.R fit <set>    # one set per run: C_base W_base WO_base C_rot W_rot WO_rot
#   Rscript final/R/06_leakage_with_rotation.R eval [B]
suppressPackageStartupMessages({ library(dplyr); library(tidyr); library(readr); library(splines); library(ranger) })
source("final/R/final_helpers.R")
args <- commandArgs(trailingOnly = TRUE)
H <- 120L; POP <- "regular"
OUT <- file.path(pop_dir(POP), "leakage_rotation"); PRED <- file.path(OUT, "preds")
dir.create(PRED, recursive = TRUE, showWarnings = FALSE)
DATA_FILE <- file.path(FINAL_DATA, "leakage_rotation_h120.rds")
OPS <- c("DepDelay", "TaxiOut")

build_data <- function() {
  study <- readRDS(file.path(FINAL_DATA, "study.rds"))
  f <- readRDS(file.path(FINAL_DATA, sprintf("features_h%03d.rds", H)))
  d <- study %>% select(flight_id, FlightDate, split, ArrDel15, all_of(SCHEDULE_VARS)) %>%
    inner_join(f, by = "flight_id") %>%
    mutate(sd_origin_none = as.integer(sd_origin_n == 0), sd_origin_n_log = log1p(sd_origin_n),
           rc_dest_3h_none = as.integer(rc_dest_3h_n == 0), rc_dest_3h_n_log = log1p(rc_dest_3h_n))
  tr <- d$split == "train"
  for (v in c("sd_origin_dep15_rate", "rc_dest_3h_rate")) d[[v]][is.na(d[[v]])] <- mean(d[[v]][tr], na.rm = TRUE)
  d$rot_turn_sched[is.na(d$rot_turn_sched)] <- median(d$rot_turn_sched[tr], na.rm = TRUE)
  d <- d %>% filter(flight_id %in% readRDS(file.path(FINAL_DATA, paste0("keep_ids_", POP, ".rds"))))
  # leaked weather (midway W columns) and operational variables
  w_src <- c(paste0(setdiff(WEATHER_VARS, "p01i_log"), "_W"), "p01i_W",
             paste0(setdiff(WEATHER_VARS, "p01i_log"), "_Dest_W_dep"), "p01i_Dest_W_dep")
  mt <- read_csv(file.path(CLOSED10, "model_table_dev.csv.gz"), show_col_types = FALSE,
                 col_select = all_of(c("flight_id", w_src, OPS)))
  for (v in WEATHER_VARS) {
    src <- if (v == "p01i_log") c("p01i_W", "p01i_Dest_W_dep") else paste0(v, c("_W", "_Dest_W_dep"))
    tf <- if (v == "p01i_log") function(x) log1p(100 * x) else identity
    mt[[paste0("wo_", v)]] <- tf(mt[[src[1]]]); mt[[paste0("wd_", v)]] <- tf(mt[[src[2]]])
  }
  d <- d %>% inner_join(mt %>% select(flight_id, starts_with("wo_"), starts_with("wd_"), all_of(OPS)), by = "flight_id")
  wcols <- c(paste0("wo_", WEATHER_VARS), paste0("wd_", WEATHER_VARS))
  need <- c(predictors_final(TRUE), wcols, OPS)
  n0 <- nrow(d); d <- d[complete.cases(d[, need]), ]
  message("flights: ", nrow(d), " (", n0 - nrow(d), " dropped: missing leaked weather or DepDelay/TaxiOut)")
  saveRDS(d, DATA_FILE)
  d
}

# swap the clean weather columns for the leaked ones
as_condition <- function(d, cond) {
  if (cond %in% c("W", "WO")) {
    d[paste0("o_", WEATHER_VARS)] <- d[paste0("wo_", WEATHER_VARS)]
    d[paste0("d_", WEATHER_VARS)] <- d[paste0("wd_", WEATHER_VARS)]
  }
  d
}
set_vars <- function(s) {
  cond <- sub("_.*", "", s); rot <- grepl("_rot$", s)
  c(predictors_final(rot), if (cond == "WO") OPS)
}
SETS <- c("C_base", "W_base", "WO_base", "C_rot", "W_rot", "WO_rot")

if (args[1] == "fit") {
  s <- args[2]; stopifnot(s %in% SETS)
  d <- if (file.exists(DATA_FILE)) readRDS(DATA_FILE) else build_data()
  d <- as_condition(d, sub("_.*", "", s)); vars <- set_vars(s)
  tr <- d[d$split == "train", ]; va <- d[d$split == "validation", ]
  save_pred <- function(model, p) saveRDS(data.frame(flight_id = va$flight_id, model = model, set = s, p = as.numeric(p)),
                                          file.path(PRED, sprintf("%s_%s.rds", model, s)))
  t0 <- Sys.time()
  terms <- ifelse(vars %in% c("dep_hour", "arr_hour"), paste0("ns(", vars, ", df = 5)"), vars)
  fit <- glm(as.formula(paste("ArrDel15 ~", paste(terms, collapse = " + "))), data = tr, family = binomial())
  save_pred("lr", predict(fit, newdata = va, type = "response")); rm(fit)
  trf <- tr[, c("ArrDel15", vars)]; trf$ArrDel15 <- factor(trf$ArrDel15, levels = c(0, 1))
  rf <- ranger(dependent.variable.name = "ArrDel15", data = trf, probability = TRUE, num.trees = 500,
               mtry = 3, min.node.size = 300, respect.unordered.factors = "order", num.threads = 4, seed = 924)
  save_pred("rf", predict(rf, data = va[, vars])$predictions[, "1"])
  message(s, ": train ", nrow(tr), ", validation ", nrow(va), ", ", round(difftime(Sys.time(), t0, units = "secs")), " s")
  quit(save = "no")
}

# ---- evaluation ----
suppressPackageStartupMessages({ library(ggplot2); library(parallel) })
source("proposal/scripts/metrics.R")
B <- if (length(args) >= 2) as.integer(args[2]) else 1000L
d <- readRDS(DATA_FILE) %>% filter(split == "validation") %>% select(flight_id, FlightDate, ArrDel15)
preds <- bind_rows(lapply(list.files(PRED, full.names = TRUE), readRDS))
wide <- preds %>% mutate(key = paste(model, set, sep = "|")) %>% select(flight_id, key, p) %>%
  pivot_wider(names_from = key, values_from = p) %>% inner_join(d, by = "flight_id") %>% arrange(FlightDate)
keys <- as.vector(outer(c("lr", "rf"), SETS, paste, sep = "|"))
stopifnot(all(keys %in% names(wide)), nrow(wide) == nrow(d), !anyNA(wide[keys]))
yv <- wide$ArrDel15; P <- as.matrix(wide[keys])
ap_vec <- function(idx) vapply(keys, function(k) average_precision(yv[idx], P[idx, k]), 0)

contr <- expand_grid(model = c("lr", "rf"), leak = c("W", "WO"), baseline = c("base", "rot"))
gains <- function(a) {
  g <- a[paste0(contr$model, "|", contr$leak, "_", contr$baseline)] - a[paste0(contr$model, "|C_", contr$baseline)]
  dd <- expand_grid(model = c("lr", "rf"), leak = c("W", "WO"))
  dd_v <- a[paste0(dd$model, "|", dd$leak, "_rot")] - a[paste0(dd$model, "|C_rot")] -
          (a[paste0(dd$model, "|", dd$leak, "_base")] - a[paste0(dd$model, "|C_base")])
  c(g, dd_v)
}
point <- ap_vec(seq_along(yv))
days <- sort(unique(wide$FlightDate)); day_idx <- split(seq_along(yv), factor(wide$FlightDate, levels = days))
t0 <- Sys.time()
reps <- do.call(rbind, mclapply(seq_len(B), function(b) {
  set.seed(30000 + b); gains(ap_vec(unlist(day_idx[sample(seq_along(days), length(days), replace = TRUE)], use.names = FALSE)))
}, mc.cores = 4))
message("bootstrap ", B, " reps in ", round(difftime(Sys.time(), t0, units = "secs")), " s")
lo <- apply(reps, 2, quantile, .025); hi <- apply(reps, 2, quantile, .975); pg <- gains(point)
nc <- nrow(contr)
res_gain <- contr %>% mutate(ap_gain = pg[1:nc], ap_lo = lo[1:nc], ap_hi = hi[1:nc])
res_dd <- expand_grid(model = c("lr", "rf"), leak = c("W", "WO")) %>%
  mutate(diff_in_gain = pg[-(1:nc)], ci_lo = lo[-(1:nc)], ci_hi = hi[-(1:nc)])
ap_tab <- tibble(key = keys, AP = point) %>% separate(key, c("model", "set"), sep = "\\|")
write_csv(ap_tab, file.path(OUT, "ap.csv")); write_csv(res_gain, file.path(OUT, "leakage_gains.csv"))
write_csv(res_dd, file.path(OUT, "gain_change.csv"))

# figure: same style as results/midway/fig_leakage_gain.png
MODEL_LABEL <- c(lr = "Logistic regression", rf = "Random forest")
BASE_LABEL <- c(base = "Clean baseline without rotation", rot = "Clean baseline with aircraft rotation")
BASE_COL <- setNames(c("#8c8b87", "#2a78d6"), BASE_LABEL)
LEAK_LABEL <- c(W = "Weather Leakage:\nAP(W) − AP(C)", WO = "Weather + Operational Leakage:\nAP(WO) − AP(C)")
fig <- res_gain %>% mutate(model = factor(MODEL_LABEL[model], levels = rev(MODEL_LABEL)),
                           baseline = factor(BASE_LABEL[baseline], levels = BASE_LABEL),
                           leak = factor(LEAK_LABEL[leak], levels = LEAK_LABEL))
theme_viz <- theme_bw(base_size = 13, base_family = "serif") +
  theme(panel.grid.minor = element_blank(), panel.grid.major = element_line(color = "#e6e5e1", linewidth = 0.4),
        axis.text = element_text(color = "black"), axis.title = element_text(color = "black", face = "bold"),
        strip.text = element_text(face = "bold", size = 12),
        strip.background = element_rect(fill = "#f7f7f7", color = "black", linewidth = 0.5),
        legend.position = "bottom", legend.title = element_blank(), legend.margin = margin(t = -5),
        plot.title = element_text(face = "bold", size = 14), plot.subtitle = element_text(size = 11, color = "#333333"),
        panel.border = element_rect(color = "black", linewidth = 0.8))
pd <- position_dodge(width = 0.5)
p <- ggplot(fig, aes(x = ap_gain, y = model, color = baseline)) +
  geom_vline(data = data.frame(leak = factor(LEAK_LABEL[["W"]], levels = LEAK_LABEL), x = 0),
             aes(xintercept = x), color = "#737373", linetype = "dashed", linewidth = 0.6) +
  geom_errorbar(aes(xmin = ap_lo, xmax = ap_hi), orientation = "y", width = 0.2, linewidth = 0.9, position = pd) +
  geom_point(size = 3, position = pd) +
  facet_wrap(~ leak, scales = "free_x", ncol = 2) +
  scale_color_manual(values = BASE_COL, breaks = unname(BASE_LABEL)) +
  scale_x_continuous(expand = expansion(mult = 0.08)) +
  labs(x = "Apparent Gain in Average Precision (95% CI)", y = NULL,
       title = "Apparent Leakage Gain With and Without Aircraft Rotation",
       subtitle = sprintf("Prediction 2 h before departure; regular-rotation flights, validation May–Jun 2025 (n = %s).",
                          format(nrow(wide), big.mark = ","))) +
  theme_viz + theme(panel.spacing = unit(1.5, "lines"))
ggsave(file.path(OUT, "fig_leakage_gain_rotation.png"), p, width = 10, height = 4.6, dpi = 270)

f3 <- function(x) sprintf("%.3f", x); f4 <- function(x) sprintf("%+.3f", x)
apc <- function(m, s) f3(ap_tab$AP[ap_tab$model == m & ap_tab$set == s])
cell <- function(m, l, b) with(res_gain[res_gain$model == m & res_gain$leak == l & res_gain$baseline == b, ], paste0(f4(ap_gain), " [", f4(ap_lo), ", ", f4(ap_hi), "]"))
cdd <- function(m, l) with(res_dd[res_dd$model == m & res_dd$leak == l, ], paste0(f4(diff_in_gain), " [", f4(ci_lo), ", ", f4(ci_hi), "]"))
md <- c("# Leakage gain with and without aircraft rotation (2 h, regular rotations, validation May–Jun 2025)", "",
  sprintf("n = %s validation flights (delay rate %s), identical in every row. 1-day block bootstrap, %d reps. RF: clean settings tuned at 2 h, held fixed.",
          format(nrow(wide), big.mark = ","), f3(mean(yv)), B), "",
  "## AP", "", "| Model | C | W | WO | C + rotation | W + rotation | WO + rotation |", "|---|---|---|---|---|---|---|",
  sapply(c("lr", "rf"), function(m) paste0("| ", MODEL_LABEL[[m]], " | ", paste(sapply(SETS, function(s) apc(m, s)), collapse = " | "), " |")), "",
  "## Leakage gain [95% CI]", "", "| Model | Contrast | Without rotation | With rotation | Change (with − without) |", "|---|---|---|---|---|",
  unlist(lapply(c("lr", "rf"), function(m) sapply(c("W", "WO"), function(l)
    paste0("| ", MODEL_LABEL[[m]], " | ", l, " − C | ", cell(m, l, "base"), " | ", cell(m, l, "rot"), " | ", cdd(m, l), " |")))))
writeLines(md, file.path(OUT, "leakage_rotation_results.md")); cat(md, sep = "\n")
