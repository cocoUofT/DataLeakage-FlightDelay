# Final study, step 11: leakage gain at every prediction time, with and without rotation in the clean model.
#   Prediction times h = 12 h, 6 h, 4 h, 2 h, 1 h, 30 min (cutoff c = scheduled departure - h); regular rotations;
#   train Jan-Apr / validation May-Jun 2025. In test mode (final_helpers.R, final/FROZEN_PLAN.md) the same code
#   trains on Jan-Jun and evaluates on the test period Jul-Sep 2025.
#   Clean predictors at each h: features_h<h>.rds from step 2 (weather at c, history before c, rotation at c).
#   Leaked weather (all h, one definition): the weather at DEPARTURE TIME = latest METAR with valid <= scheduled
#     departure and age <= 120 min, at origin and destination (a perfect forecast of departure-time weather).
#     At 2 h this is nearly identical to the midway W (latest METAR in (c, departure]); close to departure it
#     often equals the clean weather, so W - C shrinks naturally.
#   Leaked operational variables: DepDelay and TaxiOut (as midway WO).
#   Six sets per h on the SAME flights at every h: C/W/WO x (midway clean = base, clean + rotation = rot).
#   Models as step 6: LR (hours as splines), RF (mtry 3, min.node.size 300, 500 trees, seed 924); RF also
#   Platt-scaled on training OOB predictions (as step 8; report only).
#   Contrasts: W - C and WO - C within each baseline, and change (rot - base); AP and Brier; paired 1-day and
#   7-day block bootstrap, 1000 reps, same draws as steps 7-9.
# Output: final/results/regular/leakage_horizon/{metrics.csv, contrasts.csv, fig_leakage_by_horizon.png, fig_leakage_by_horizon_main.png,
#         leakage_horizon_results.md}; data and predictions in final/data/leak_horizon/ (git-ignored)
# Run from the project root:
#   Rscript final/R/11_leakage_by_horizon.R build
#   Rscript final/R/11_leakage_by_horizon.R fit <h> <set> [<set> ...]   # sets: C_base W_base WO_base C_rot W_rot WO_rot
#   Rscript final/R/11_leakage_by_horizon.R boot <block> <h> [first last] # block 1 or 7; optional replicate range
#   Rscript final/R/11_leakage_by_horizon.R report
suppressPackageStartupMessages({ library(dplyr); library(tidyr); library(readr); library(splines); library(ranger) })
source("final/R/final_helpers.R")
source("proposal/scripts/metrics.R")
args <- commandArgs(trailingOnly = TRUE)
POP <- "regular"
OUT <- file.path(pop_dir(POP), "leakage_horizon"); dir.create(OUT, showWarnings = FALSE)
WD <- file.path(FINAL_DATA, "leak_horizon"); dir.create(WD, showWarnings = FALSE)
OPS <- c("DepDelay", "TaxiOut")
SETS <- c("C_base", "W_base", "WO_base", "C_rot", "W_rot", "WO_rot")
lg <- function(p) qlogis(pmin(pmax(p, 1e-4), 1 - 1e-4))
data_file <- function(h) file.path(WD, sprintf("data_h%03d.rds", h))
pred_file <- function(h, s) file.path(WD, sprintf("pred_h%03d_%s.rds", h, s))

if (args[1] == "build") {
  study <- readRDS(file.path(FINAL_DATA, "study.rds"))
  weather <- readRDS(file.path(FINAL_DATA, "weather.rds"))
  airports10 <- read_csv("config/airports.csv", show_col_types = FALSE)$iata
  # departure-time weather (same matching rule as step 2, at the scheduled departure instead of the cutoff)
  SCALE <- 1e8
  weather <- weather[order(match(weather$iata, airports10), weather$valid_min), ]
  wk <- match(weather$iata, airports10); wcomp <- wk * SCALE + weather$valid_min
  stopifnot(!is.unsorted(wcomp), !anyNA(wk))
  tmin <- study$dep_sched
  dep_weather <- function(airport, prefix) {
    qk <- match(as.character(airport), airports10)
    idx <- findInterval(qk * SCALE + tmin, wcomp); ok <- idx > 0
    ok[ok] <- wk[idx[ok]] == qk[ok] & (tmin[ok] - weather$valid_min[idx[ok]]) <= 120
    vals <- weather[ifelse(ok, idx, NA), WEATHER_VARS]; names(vals) <- paste0(prefix, WEATHER_VARS); vals
  }
  leak <- bind_cols(tibble(flight_id = study$flight_id), dep_weather(study$Origin, "wo_"), dep_weather(study$Dest, "wd_"),
                    study[, OPS])
  keep <- readRDS(file.path(FINAL_DATA, "keep_ids_regular.rds"))
  wcols <- c(paste0("wo_", WEATHER_VARS), paste0("wd_", WEATHER_VARS))
  leak <- leak[leak$flight_id %in% keep & complete.cases(leak[, c(wcols, OPS)]), ]
  message("regular flights: ", length(keep), "; with departure-time weather and DepDelay/TaxiOut: ", nrow(leak))
  # evaluation flights of a carrier that never occurs in the training data cannot be scored by the fitted models;
  # they are dropped (none in validation; 8 test flights of one regional carrier, see final/FROZEN_PLAN.md)
  car <- as.character(study$Reporting_Airline); tr_s <- study$split == "train" & study$flight_id %in% leak$flight_id
  unseen <- study$flight_id[study$split == EVAL_SPLIT & !(car %in% unique(car[tr_s]))]
  message(EVAL_SPLIT, " flights dropped (carrier not in training data): ", sum(leak$flight_id %in% unseen))
  leak <- leak[!leak$flight_id %in% unseen, ]
  for (h in HORIZONS) {   # clean predictors at h, prepared exactly as 03_fit_by_horizon.R
    f <- readRDS(file.path(FINAL_DATA, sprintf("features_h%03d.rds", h)))
    d <- study %>% select(flight_id, FlightDate, split, ArrDel15, all_of(SCHEDULE_VARS)) %>%
      inner_join(f, by = "flight_id") %>%
      mutate(sd_origin_none = as.integer(sd_origin_n == 0), sd_origin_n_log = log1p(sd_origin_n),
             rc_dest_3h_none = as.integer(rc_dest_3h_n == 0), rc_dest_3h_n_log = log1p(rc_dest_3h_n))
    tr <- d$split == "train"
    for (v in c("sd_origin_dep15_rate", "rc_dest_3h_rate")) d[[v]][is.na(d[[v]])] <- mean(d[[v]][tr], na.rm = TRUE)
    d$rot_turn_sched[is.na(d$rot_turn_sched)] <- median(d$rot_turn_sched[tr], na.rm = TRUE)
    d <- d %>% inner_join(leak, by = "flight_id")
    stopifnot(all(complete.cases(d[, predictors_final(TRUE)])))
    saveRDS(d, data_file(h))
    message("h = ", h, ": ", nrow(d), " flights (train ", sum(d$split == "train"), ", ", EVAL_SPLIT, " ", sum(d$split == EVAL_SPLIT), ")")
  }
  quit(save = "no")
}

as_condition <- function(d, cond) {
  if (cond %in% c("W", "WO")) {
    d[paste0("o_", WEATHER_VARS)] <- d[paste0("wo_", WEATHER_VARS)]
    d[paste0("d_", WEATHER_VARS)] <- d[paste0("wd_", WEATHER_VARS)]
  }
  d
}
set_vars <- function(s) c(predictors_final(grepl("_rot$", s)), if (sub("_.*", "", s) == "WO") OPS)

if (args[1] == "fit") {
  h <- as.integer(args[2]); sets <- args[-(1:2)]; stopifnot(h %in% HORIZONS, all(sets %in% SETS))
  d0 <- readRDS(data_file(h))
  for (s in sets) {
    t0 <- Sys.time()
    d <- as_condition(d0, sub("_.*", "", s)); vars <- set_vars(s)
    tr <- d[d$split == "train", ]; va <- d[d$split == EVAL_SPLIT, ]
    terms <- ifelse(vars %in% c("dep_hour", "arr_hour"), paste0("ns(", vars, ", df = 5)"), vars)
    fit <- suppressWarnings(glm(as.formula(paste("ArrDel15 ~", paste(terms, collapse = " + "))), data = tr, family = binomial()))
    p_lr <- as.numeric(predict(fit, newdata = va, type = "response")); rm(fit)
    trf <- tr[, c("ArrDel15", vars)]; trf$ArrDel15 <- factor(trf$ArrDel15, levels = c(0, 1))
    rf <- ranger(dependent.variable.name = "ArrDel15", data = trf, probability = TRUE, num.trees = 500,
                 mtry = 3, min.node.size = 300, respect.unordered.factors = "order", num.threads = 4, seed = 924)
    p_oob <- rf$predictions[, "1"]; p_rf <- predict(rf, data = va[, vars])$predictions[, "1"]; rm(rf)
    ab <- unname(coef(glm(tr$ArrDel15 ~ lg(p_oob), family = binomial())))
    saveRDS(data.frame(flight_id = va$flight_id, lr = p_lr, rf = p_rf, rfcal = plogis(ab[1] + ab[2] * lg(p_rf))), pred_file(h, s))
    message("h = ", h, " ", s, ": ", round(difftime(Sys.time(), t0, units = "secs")), " s")
  }
  quit(save = "no")
}

# ---- shared by boot and report ----
yd <- readRDS(data_file(120)) %>% filter(split == EVAL_SPLIT) %>% select(flight_id, FlightDate, ArrDel15) %>% arrange(FlightDate, flight_id)
yv <- yd$ArrDel15
load_P <- function(h) {
  m <- do.call(cbind, lapply(SETS, function(s) {
    p <- readRDS(pred_file(h, s)); p <- p[match(yd$flight_id, p$flight_id), ]
    stopifnot(!anyNA(p$lr)); out <- as.matrix(p[, c("lr", "rf", "rfcal")])
    colnames(out) <- paste(c("lr", "rf", "rfcal"), s, sep = "|"); out
  }))
  m
}
days <- sort(unique(yd$FlightDate)); day_idx <- split(seq_along(yv), factor(yd$FlightDate, levels = days))
draw <- function(block) {
  if (block == 1) sel <- sample(seq_along(days), length(days), replace = TRUE) else {
    starts <- sample(seq_along(days), ceiling(length(days) / block), replace = TRUE)
    sel <- unlist(lapply(starts, function(s) ((s - 1 + 0:(block - 1)) %% length(days)) + 1))[seq_along(days)]
  }
  unlist(day_idx[sel], use.names = FALSE)
}
# contrasts: AP for lr / rf; Brier for lr / rf / rfcal
ct <- bind_rows(expand_grid(metric = "AP", model = c("lr", "rf"), leak = c("W", "WO"), baseline = c("base", "rot", "change")),
                expand_grid(metric = "Brier", model = c("lr", "rf", "rfcal"), leak = c("W", "WO"), baseline = c("base", "rot", "change")))
contrast_values <- function(P, idx) {
  y <- yv[idx]
  val <- function(me, mo, s) { p <- P[idx, paste(mo, s, sep = "|")]; if (me == "AP") average_precision(y, p) else mean((p - y)^2) }
  cache <- list()
  get <- function(me, mo, s) { k <- paste(me, mo, s); if (is.null(cache[[k]])) cache[[k]] <<- val(me, mo, s); cache[[k]] }
  vapply(seq_len(nrow(ct)), function(i) {
    me <- ct$metric[i]; mo <- ct$model[i]; l <- ct$leak[i]
    g <- function(b) get(me, mo, paste0(l, "_", b)) - get(me, mo, paste0("C_", b))
    switch(ct$baseline[i], base = g("base"), rot = g("rot"), change = g("rot") - g("base"))
  }, 0)
}

if (args[1] == "boot") {
  suppressPackageStartupMessages(library(parallel))
  block <- as.integer(args[2]); h <- as.integer(args[3]); B <- 1000L
  # optional replicate range (for machines with a time limit per call): chunks are saved separately and
  # combined by read_boot(); the seeds depend only on the replicate number, so chunking does not change results
  rng <- if (length(args) >= 5) as.integer(args[4]):as.integer(args[5]) else seq_len(B)
  P <- load_P(h); t0 <- Sys.time()
  reps <- do.call(rbind, mclapply(rng, function(b) {
    set.seed(30000 + 1000 * (block - 1) + b); contrast_values(P, draw(block)) }, mc.cores = max(1, min(4, detectCores()))))
  saveRDS(reps, if (length(rng) == B) file.path(WD, sprintf("boot_h%03d_block%d.rds", h, block)) else
                  file.path(WD, sprintf("bootpart_h%03d_block%d_%04d.rds", h, block, rng[1])))
  message("h = ", h, ", block ", block, ", reps ", rng[1], "-", max(rng), ": ", round(difftime(Sys.time(), t0, units = "secs")), " s")
  quit(save = "no")
}

# ---- report ----
suppressPackageStartupMessages(library(ggplot2))
read_boot <- function(h, block) {
  f <- file.path(WD, sprintf("boot_h%03d_block%d.rds", h, block))
  reps <- if (file.exists(f)) readRDS(f) else
    do.call(rbind, lapply(sort(list.files(WD, pattern = sprintf("^bootpart_h%03d_block%d_", h, block), full.names = TRUE)), readRDS))
  stopifnot(nrow(reps) == 1000L); reps
}
res <- bind_rows(lapply(HORIZONS, function(h) {
  P <- load_P(h); pt <- contrast_values(P, seq_along(yv))
  bind_rows(lapply(c(1L, 7L), function(block) {
    reps <- read_boot(h, block)
    ct %>% mutate(horizon = h, block_days = block, estimate = pt,
                  lo = apply(reps, 2, quantile, .025), hi = apply(reps, 2, quantile, .975))
  }))
}))
write_csv(res, file.path(OUT, "contrasts.csv"))
mt <- bind_rows(lapply(HORIZONS, function(h) { P <- load_P(h)
  tibble(key = colnames(P)) %>% separate(key, c("model", "set"), sep = "\\|", remove = FALSE) %>%
    mutate(horizon = h, AP = vapply(key, function(k) average_precision(yv, P[, k]), 0),
           Brier = vapply(key, function(k) mean((P[, k] - yv)^2), 0)) %>% select(-key) }))
write_csv(mt, file.path(OUT, "metrics.csv"))
# calibration slope at 2 h, as in step 8 (1 = ideal; > 1 = probabilities too close to the middle)
lg <- function(p) qlogis(pmin(pmax(p, 1e-4), 1 - 1e-4))
P2 <- load_P(120)
cs <- tibble(key = colnames(P2)) %>% separate(key, c("model", "set"), sep = "\\|", remove = FALSE) %>%
  mutate(horizon = 120, slope = vapply(key, function(k) unname(coef(glm(yv ~ lg(P2[, k]), family = binomial()))[2]), 0)) %>% select(-key)
write_csv(cs, file.path(OUT, "calibration_slopes.csv"))

# figure: AP leakage gain by prediction time; rows = leak, columns = model; lines = clean baseline
MODEL_LABEL <- c(lr = "Logistic regression", rf = "Random forest")
BASE_LABEL <- c(base = "Clean model without rotation", rot = "Clean model with aircraft rotation")
LEAK_LABEL <- c(W = "Weather leakage: AP(W) − AP(C)", WO = "Weather + operational leakage: AP(WO) − AP(C)")
fig <- res %>% filter(metric == "AP", block_days == 1, baseline != "change") %>%
  mutate(x = factor(horizon_label(horizon), levels = horizon_label(HORIZONS)),
         model = factor(MODEL_LABEL[model], levels = MODEL_LABEL), base = factor(BASE_LABEL[baseline], levels = BASE_LABEL),
         leak = factor(LEAK_LABEL[leak], levels = LEAK_LABEL))
# Two versions with IDENTICAL axes (for a two-step presentation): main clean model only, then both baselines.
# The hidden line is drawn fully transparent so that points sit at the same positions in both figures.
pd <- position_dodge(width = 0.3)
YMAX <- ceiling(max(fig$hi) * 20) / 20
leak_plot <- function(show) {   # no title: the report caption describes the figure
  alpha_vals <- setNames(ifelse(names(BASE_LABEL) %in% show, 1, 0), BASE_LABEL)
  ggplot(fig, aes(x, estimate, color = base, group = base, alpha = base)) +
    geom_hline(yintercept = 0, color = "#8f8e88", linewidth = 0.4) +
    geom_line(linewidth = 0.9, position = pd) + geom_point(size = 2.4, position = pd) +
    geom_errorbar(aes(ymin = lo, ymax = hi), width = 0.15, linewidth = 0.7, position = pd) +
    facet_grid(leak ~ model, labeller = label_wrap_gen(width = 32)) +   # same y scale in every panel
    scale_y_continuous(limits = c(0, YMAX), breaks = seq(0, 1, by = 0.1)) +
    scale_color_manual(values = setNames(c("#8c8b87", "#2a78d6"), BASE_LABEL), breaks = unname(BASE_LABEL[show])) +
    scale_alpha_manual(values = alpha_vals, guide = "none") +
    labs(x = "Prediction time (before scheduled departure)", y = "Apparent AP gain (95% CI)", color = NULL) +
    theme_bw(base_size = 12) + theme(legend.position = "bottom", panel.grid.minor = element_blank(),
                                     strip.text = element_text(face = "bold"))
}
ggsave(file.path(OUT, "fig_leakage_by_horizon_main.png"),
       leak_plot("rot"), width = 10.5, height = 7, dpi = 240, bg = "white")
ggsave(file.path(OUT, "fig_leakage_by_horizon.png"),
       leak_plot(c("base", "rot")),
       width = 10.5, height = 7, dpi = 240, bg = "white")

f3 <- function(x) sprintf("%+.3f", x); f4 <- function(x) sprintf("%+.4f", x)
cell <- function(me, mo, l, b, h, bl = 1L) { r <- res[res$metric == me & res$model == mo & res$leak == l & res$baseline == b & res$horizon == h & res$block_days == bl, ]
  f <- if (me == "Brier" && l == "W") f4 else f3; paste0(f(r$estimate), " [", f(r$lo), ", ", f(r$hi), "]") }
tab <- function(me, mo) c(sprintf("### %s, %s", me, MODEL_LABEL[[if (mo == "rfcal") "rf" else mo]]), "",
  "| Time | W − C without rotation | W − C with rotation | Change | WO − C without rotation | WO − C with rotation | Change |", "|---|---|---|---|---|---|---|",
  sapply(HORIZONS, function(h) paste0("| ", horizon_label(h), " | ", paste(sapply(c("W", "WO"), function(l)
    paste(cell(me, mo, l, "base", h), cell(me, mo, l, "rot", h), cell(me, mo, l, "change", h), sep = " | ")), collapse = " | "), " |")), "")
apt <- function(mo) c(sprintf("### AP, %s", MODEL_LABEL[[mo]]), "", paste0("| Time | ", paste(SETS, collapse = " | "), " |"), "|---|---|---|---|---|---|---|",
  sapply(HORIZONS, function(h) paste0("| ", horizon_label(h), " | ", paste(sapply(SETS, function(s)
    sprintf("%.3f", mt$AP[mt$model == mo & mt$set == s & mt$horizon == h])), collapse = " | "), " |")), "")
md <- c(sprintf("# Leakage gain by prediction time, with and without rotation (regular rotations, %s)", EVAL_LABEL), "",
  sprintf("n = %s evaluation flights (delay rate %.3f), the same at every prediction time. Leaked weather = latest METAR at or before scheduled departure (≤ 120 min old). 95%% CIs: 1-day block bootstrap, 1000 reps (7-day in contrasts.csv).",
          format(length(yv), big.mark = ","), mean(yv)), "",
  "## AP by set", "", apt("lr"), apt("rf"),
  "## AP leakage gain [95% CI]", "", tab("AP", "lr"), tab("AP", "rf"),
  "## Brier change, leaky − clean [95% CI] (negative = leaky set better); RF raw and Platt-scaled", "",
  tab("Brier", "lr"), tab("Brier", "rf"), sub("Random forest", "Random forest (Platt-scaled)", tab("Brier", "rfcal")))
writeLines(md, file.path(OUT, "leakage_horizon_results.md")); cat(md, sep = "\n")
