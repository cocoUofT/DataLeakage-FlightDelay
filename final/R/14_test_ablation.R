# Final study, step 14: grouped ablation of the clean predictors at 2 h in TEST mode (final/FROZEN_PLAN.md).
#   Same design as step 9 (four groups; drop_<g> and only_<g>; LR and RF with the frozen settings), but built on
#   the step-11 data so that it runs in either mode: the reference (clean + rotation) and drop_rotation
#   (= clean without rotation) reuse the step-11 predictions at 2 h (C_rot, C_base).
#   AP only (the main metric); paired 1-day block bootstrap, 1000 reps, seeds 30000 + b as everywhere.
# Output: <FINAL_RES>/regular/ablation/{ablation_metrics.csv, ablation_contrasts.csv, fig_ablation.png, ablation_results.md};
#         predictions in <FINAL_DATA>/ablation/ (git-ignored)
# Run from the project root, with the test-mode environment variables (final/run_test_evaluation.sh):
#   Rscript final/R/14_test_ablation.R fit <variant>   # drop_schedule drop_history drop_weather
#                                                     # only_schedule only_history only_weather only_rotation
#   Rscript final/R/14_test_ablation.R report
suppressPackageStartupMessages({ library(dplyr); library(tidyr); library(readr); library(splines); library(ranger) })
source("final/R/final_helpers.R")
source("proposal/scripts/metrics.R")
args <- commandArgs(trailingOnly = TRUE)
OUT <- file.path(pop_dir("regular"), "ablation"); dir.create(OUT, recursive = TRUE, showWarnings = FALSE)
ABL <- file.path(FINAL_DATA, "ablation"); dir.create(ABL, showWarnings = FALSE)
WD <- file.path(FINAL_DATA, "leak_horizon"); DATA_FILE <- file.path(WD, "data_h120.rds")
GROUPS <- list(schedule = SCHEDULE_VARS, history = HISTORY_VARS, weather = WEATHER_COLS, rotation = ROTATION_VARS)
GROUP_LABEL <- c(schedule = "Schedule", history = "History rates", weather = "Weather at cutoff", rotation = "Aircraft rotation")
FULL <- predictors_final(TRUE)
FIT_VARIANTS <- c(paste0("drop_", c("schedule", "history", "weather")), paste0("only_", names(GROUPS)))
variant_vars <- function(v) {
  g <- sub("^(drop|only)_", "", v)
  if (startsWith(v, "drop_")) setdiff(FULL, GROUPS[[g]]) else GROUPS[[g]]
}

if (args[1] == "fit") {
  v <- args[2]; stopifnot(v %in% FIT_VARIANTS)
  d <- readRDS(DATA_FILE); vars <- variant_vars(v)
  tr <- d[d$split == "train", ]; va <- d[d$split == EVAL_SPLIT, ]
  t0 <- Sys.time()
  terms <- ifelse(vars %in% c("dep_hour", "arr_hour"), paste0("ns(", vars, ", df = 5)"), vars)
  fit <- suppressWarnings(glm(as.formula(paste("ArrDel15 ~", paste(terms, collapse = " + "))), data = tr, family = binomial()))
  p_lr <- as.numeric(predict(fit, newdata = va, type = "response")); rm(fit)
  trf <- tr[, c("ArrDel15", vars)]; trf$ArrDel15 <- factor(trf$ArrDel15, levels = c(0, 1))
  rf <- ranger(dependent.variable.name = "ArrDel15", data = trf, probability = TRUE, num.trees = 500,
               mtry = min(3, length(vars)), min.node.size = 300, respect.unordered.factors = "order", num.threads = 4, seed = 924)
  saveRDS(data.frame(flight_id = va$flight_id, lr = p_lr, rf = predict(rf, data = va[, vars])$predictions[, "1"]),
          file.path(ABL, sprintf("%s.rds", v)))
  message(v, ": ", length(vars), " predictors; ", round(difftime(Sys.time(), t0, units = "secs")), " s")
  quit(save = "no")
}

# ---- report ----
suppressPackageStartupMessages(library(parallel))
B <- 1000L
yd <- readRDS(DATA_FILE) %>% filter(split == EVAL_SPLIT) %>% select(flight_id, FlightDate, ArrDel15) %>% arrange(FlightDate, flight_id)
yv <- yd$ArrDel15
VARIANTS <- c("full", paste0("drop_", names(GROUPS)), paste0("only_", names(GROUPS)))
pred_of <- function(v) {
  f <- switch(v, full = file.path(WD, "pred_h120_C_rot.rds"), drop_rotation = file.path(WD, "pred_h120_C_base.rds"),
              file.path(ABL, sprintf("%s.rds", v)))
  p <- readRDS(f); p <- p[match(yd$flight_id, p$flight_id), c("lr", "rf")]; stopifnot(!anyNA(p))
  m <- as.matrix(p); colnames(m) <- paste(c("lr", "rf"), v, sep = "|"); m
}
P <- do.call(cbind, lapply(VARIANTS, pred_of)); keys <- colnames(P)
ap_vec <- function(idx) vapply(keys, function(k) average_precision(yv[idx], P[idx, k]), 0)
ct <- expand_grid(model = c("lr", "rf"), group = names(GROUPS))
loss <- function(a) a[paste0(ct$model, "|full")] - a[paste0(ct$model, "|drop_", ct$group)]
days <- sort(unique(yd$FlightDate)); day_idx <- split(seq_along(yv), factor(yd$FlightDate, levels = days))
point <- ap_vec(seq_along(yv)); t0 <- Sys.time()
reps <- do.call(rbind, mclapply(seq_len(B), function(b) {
  set.seed(30000 + b); loss(ap_vec(unlist(day_idx[sample(seq_along(days), length(days), replace = TRUE)], use.names = FALSE)))
}, mc.cores = max(1, min(4, detectCores()))))
message("bootstrap: ", round(difftime(Sys.time(), t0, units = "secs")), " s")
res <- ct %>% mutate(metric = "AP", loss = loss(point), lo = apply(reps, 2, quantile, .025), hi = apply(reps, 2, quantile, .975),
                     block_days = 1L, bootstrap_reps = B)
write_csv(res, file.path(OUT, "ablation_contrasts.csv"))
mt <- tibble(key = keys, AP = point) %>% separate(key, c("model", "variant"), sep = "\\|") %>%
  mutate(n_predictors = vapply(variant, function(v) if (v == "full") length(FULL) else length(variant_vars(v)), 0L))
write_csv(mt, file.path(OUT, "ablation_metrics.csv"))
# figure, as step 9: AP lost when each group is removed (left) and AP of each group alone (right);
# both panels have the same x-axis span (same scale), with different starting points
suppressPackageStartupMessages(library(ggplot2))
MODEL_LABEL <- c(lr = "Logistic regression", rf = "Random forest")
f1 <- res %>% transmute(model = MODEL_LABEL[model], group = GROUP_LABEL[group], value = loss, lo, hi,
                        panel = "AP lost when the group is removed\n(from clean + rotation, 95% CI)")
f2 <- mt %>% filter(startsWith(variant, "only_")) %>%
  transmute(model = MODEL_LABEL[model], group = GROUP_LABEL[sub("only_", "", variant)], value = AP, lo = NA_real_, hi = NA_real_,
            panel = "AP with the group alone\n(dotted line: no-skill AP = delay rate)")
figd <- bind_rows(f1, f2) %>% mutate(group = factor(group, levels = rev(GROUP_LABEL)), model = factor(model, levels = MODEL_LABEL))
SPAN <- 0.35; ybar <- mean(yv)
x1 <- min(-0.01, floor(min(f1$lo) * 100) / 100); x2 <- floor(min(f2$value, ybar) * 100) / 100
stopifnot(max(f1$hi) < x1 + SPAN, max(f2$value) < x2 + SPAN)
lims <- data.frame(panel = rep(c(unique(f1$panel), unique(f2$panel)), each = 2), x = c(x1, x1 + SPAN, x2, x2 + SPAN))
pd <- position_dodge(width = 0.55)
pfig <- ggplot(figd, aes(value, group, color = model)) +
  geom_vline(data = data.frame(panel = unique(f2$panel), x = ybar), aes(xintercept = x), linetype = "dotted", color = "#737373") +
  geom_vline(data = data.frame(panel = unique(f1$panel), x = 0), aes(xintercept = x), linetype = "dashed", color = "#737373") +
  geom_errorbar(aes(xmin = lo, xmax = hi), orientation = "y", width = 0.25, linewidth = 0.8, position = pd, na.rm = TRUE) +
  geom_point(size = 2.8, position = pd) + facet_wrap(~ panel, scales = "free_x") +
  geom_blank(data = lims, aes(x = x), inherit.aes = FALSE) +
  scale_x_continuous(breaks = round(seq(-1, 1, by = 0.05), 10), expand = c(0, 0)) +
  scale_color_manual(values = c("#1b5fa8", "#2f8f5b")) +
  labs(x = "Average precision", y = NULL, color = NULL, title = "Which legitimate information carries the clean model?",
       caption = "Both panels share one scale (span 0.35 AP).",
       subtitle = sprintf("Prediction 2 h before departure; regular-rotation flights, %s (n = %s).", EVAL_LABEL, format(length(yv), big.mark = ","))) +
  theme_bw(base_size = 13) + theme(legend.position = "bottom", panel.grid.minor = element_blank(),
                                   strip.text = element_text(face = "bold"), panel.spacing = unit(1.5, "lines"),
                                   plot.margin = margin(8, 24, 8, 8))
ggsave(file.path(OUT, "fig_ablation.png"), pfig, width = 10.5, height = 4.8, dpi = 240, bg = "white")

f3 <- function(x) sprintf("%.3f", x); sp <- function(x) sprintf("%+.3f", x)
ap <- function(m, v) f3(mt$AP[mt$model == m & mt$variant == v])
ci <- function(m, g) { r <- res[res$model == m & res$group == g, ]; paste0(sp(r$loss), " [", sp(r$lo), ", ", sp(r$hi), "]") }
md <- c(sprintf("# Grouped ablation of the clean predictors (2 h, regular rotations, %s)", EVAL_LABEL), "",
  sprintf("n = %s evaluation flights (delay rate %s = no-skill AP); reference = clean + rotation (%d predictors). 1-day block bootstrap, %d reps.",
          format(length(yv), big.mark = ","), f3(mean(yv)), length(FULL), B), "",
  "## AP by variant", "", "| Variant | Predictors | LR AP | RF AP |", "|---|---|---|---|",
  sapply(VARIANTS, function(v) sprintf("| %s | %d | %s | %s |", v, mt$n_predictors[mt$variant == v][1], ap("lr", v), ap("rf", v))), "",
  "## AP lost when each group is removed [95% CI]", "", "| Group | Logistic regression | Random forest |", "|---|---|---|",
  sapply(names(GROUPS), function(g) sprintf("| %s | %s | %s |", GROUP_LABEL[[g]], ci("lr", g), ci("rf", g))))
writeLines(md, file.path(OUT, "ablation_results.md")); cat(md, sep = "\n")
