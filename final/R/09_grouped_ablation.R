# Final study, step 9: grouped ablation of the clean predictors at 2 h (regular rotations, validation).
#   Which kinds of legitimate information carry the clean model? Reference = clean + rotation (C_rot of step 6).
#   Four groups (final_helpers.R): schedule (9), history rates (20), weather at the cutoff (16), aircraft rotation (6).
#     drop_<g>: reference without group g  -> AP loss = AP(reference) - AP(drop_g)  (unique contribution of g)
#     only_<g>: group g alone             -> what g achieves by itself (no-skill AP = delay rate)
#   Same flights (step 6 data), same models and settings: LR (hours as splines) and RF (mtry 3, min.node.size 300,
#   500 trees, seed 924); RF Brier after Platt scaling on training OOB predictions (as in step 8).
#   Reference and drop_rotation (= C_base) reuse the step 6/8 predictions. Paired 1-day and 7-day block bootstrap,
#   1000 reps, same draws as steps 7-8.
#   Note: drop-one losses measure UNIQUE information; groups that overlap (e.g. history vs weather) can each look small.
# Output: final/results/regular/ablation/{ablation_metrics.csv, ablation_contrasts.csv, fig_ablation.png,
#         ablation_results.md}; predictions in final/data/ablation/ (git-ignored)
# Run from the project root:
#   Rscript final/R/09_grouped_ablation.R fit <variant>   # drop_schedule drop_history drop_weather
#                                                        # only_schedule only_history only_weather only_rotation
#   Rscript final/R/09_grouped_ablation.R report [B]
#   Rscript final/R/09_grouped_ablation.R fig          # redraw the figure from the saved csv files
suppressPackageStartupMessages({ library(dplyr); library(tidyr); library(readr); library(splines); library(ranger) })
source("final/R/final_helpers.R")
source("proposal/scripts/metrics.R")
args <- commandArgs(trailingOnly = TRUE)
POP <- "regular"
OUT <- file.path(pop_dir(POP), "ablation"); dir.create(OUT, showWarnings = FALSE)
ABL <- file.path(FINAL_DATA, "ablation"); dir.create(ABL, showWarnings = FALSE)
LRO <- file.path(pop_dir(POP), "leakage_rotation", "preds"); CAL <- file.path(FINAL_DATA, "rf_cal")
DATA_FILE <- file.path(FINAL_DATA, "leakage_rotation_h120.rds")
lg <- function(p) qlogis(pmin(pmax(p, 1e-4), 1 - 1e-4))

GROUPS <- list(schedule = SCHEDULE_VARS, history = HISTORY_VARS, weather = WEATHER_COLS, rotation = ROTATION_VARS)
GROUP_LABEL <- c(schedule = "Schedule", history = "History rates", weather = "Weather at cutoff", rotation = "Aircraft rotation")
FULL <- predictors_final(TRUE)
# figure: AP loss when each group is dropped (left) and AP of each group alone (right)
make_fig <- function(res, mt, ybar, n) {
  MODEL_LABEL <- c(lr = "Logistic regression", rf = "Random forest")
  f1 <- res %>% filter(metric == "AP", block_days == 1) %>%
    transmute(model = MODEL_LABEL[model], group = GROUP_LABEL[group], value = loss, lo, hi,
              panel = "AP lost when the group is removed\n(from clean + rotation, 95% CI)")
  f2 <- mt %>% filter(startsWith(variant, "only_")) %>%
    transmute(model = MODEL_LABEL[model], group = GROUP_LABEL[sub("only_", "", variant)], value = AP, lo = NA_real_, hi = NA_real_,
              panel = "AP with the group alone\n(dotted line: no-skill AP = delay rate)")
  fig <- bind_rows(f1, f2) %>% mutate(group = factor(group, levels = rev(GROUP_LABEL)), model = factor(model, levels = MODEL_LABEL))
  # both panels share one scale (same span, different start points), as in every compared figure
  SPAN <- 0.35
  lims <- data.frame(panel = rep(c(unique(f1$panel), unique(f2$panel)), each = 2),
                     x = c(-0.01, -0.01 + SPAN, 0.25, 0.25 + SPAN))
  stopifnot(min(f1$lo) > -0.01, max(f1$hi) < -0.01 + SPAN, min(f2$value, ybar) > 0.25, max(f2$value) < 0.25 + SPAN)
  pd <- position_dodge(width = 0.55)
  p <- ggplot(fig, aes(value, group, color = model)) +
    geom_vline(data = data.frame(panel = unique(f2$panel), x = ybar), aes(xintercept = x), linetype = "dotted", color = "#737373") +
    geom_vline(data = data.frame(panel = unique(f1$panel), x = 0), aes(xintercept = x), linetype = "dashed", color = "#737373") +
    geom_errorbar(aes(xmin = lo, xmax = hi), orientation = "y", width = 0.25, linewidth = 0.8, position = pd, na.rm = TRUE) +
    geom_point(size = 2.8, position = pd) + facet_wrap(~ panel, scales = "free_x") +
    geom_blank(data = lims, aes(x = x), inherit.aes = FALSE) +
    scale_x_continuous(breaks = round(seq(-1, 1, by = 0.05), 10), expand = c(0, 0)) +
    scale_color_manual(values = c("#1b5fa8", "#2f8f5b")) +
    labs(x = "Average precision", y = NULL, color = NULL, title = "Which legitimate information carries the clean model?",
         caption = "Both panels share one scale (span 0.35 AP).",
         subtitle = sprintf("Prediction 2 h before departure; regular-rotation flights, validation May–Jun 2025 (n = %s).",
                            format(n, big.mark = ","))) +
    theme_bw(base_size = 13) + theme(legend.position = "bottom", panel.grid.minor = element_blank(),
                                     strip.text = element_text(face = "bold"), panel.spacing = unit(1.5, "lines"),
                                     plot.margin = margin(8, 24, 8, 8))
  ggsave(file.path(OUT, "fig_ablation.png"), p, width = 10.5, height = 4.8, dpi = 240, bg = "white")
}

# figure only, from the saved results:  Rscript final/R/09_grouped_ablation.R fig
if (args[1] == "fig") {
  suppressPackageStartupMessages(library(ggplot2))
  y <- readRDS(DATA_FILE)$ArrDel15[readRDS(DATA_FILE)$split == "validation"]
  make_fig(read_csv(file.path(OUT, "ablation_contrasts.csv"), show_col_types = FALSE),
           read_csv(file.path(OUT, "ablation_metrics.csv"), show_col_types = FALSE), mean(y), length(y))
  quit(save = "no")
}
FIT_VARIANTS <- c(paste0("drop_", c("schedule", "history", "weather")), paste0("only_", names(GROUPS)))
variant_vars <- function(v) {
  g <- sub("^(drop|only)_", "", v)
  if (startsWith(v, "drop_")) setdiff(FULL, GROUPS[[g]]) else GROUPS[[g]]
}

if (args[1] == "fit") {
  v <- args[2]; stopifnot(v %in% FIT_VARIANTS)
  d <- readRDS(DATA_FILE); vars <- variant_vars(v)
  tr <- d[d$split == "train", ]; va <- d[d$split == "validation", ]
  t0 <- Sys.time()
  terms <- ifelse(vars %in% c("dep_hour", "arr_hour"), paste0("ns(", vars, ", df = 5)"), vars)
  fit <- glm(as.formula(paste("ArrDel15 ~", paste(terms, collapse = " + "))), data = tr, family = binomial())
  p_lr <- as.numeric(predict(fit, newdata = va, type = "response")); rm(fit)
  trf <- tr[, c("ArrDel15", vars)]; trf$ArrDel15 <- factor(trf$ArrDel15, levels = c(0, 1))
  rf <- ranger(dependent.variable.name = "ArrDel15", data = trf, probability = TRUE, num.trees = 500,
               mtry = min(3, length(vars)), min.node.size = 300, respect.unordered.factors = "order", num.threads = 4, seed = 924)
  p_oob <- rf$predictions[, "1"]; p_rf <- predict(rf, data = va[, vars])$predictions[, "1"]; rm(rf)
  ab <- unname(coef(glm(tr$ArrDel15 ~ lg(p_oob), family = binomial())))
  saveRDS(data.frame(flight_id = va$flight_id, variant = v, lr = p_lr, rf_raw = p_rf, rf = plogis(ab[1] + ab[2] * lg(p_rf))),
          file.path(ABL, sprintf("%s.rds", v)))
  message(v, ": ", length(vars), " predictors; Platt b = ", round(ab[2], 2), "; ", round(difftime(Sys.time(), t0, units = "secs")), " s")
  quit(save = "no")
}

# ---- report ----
suppressPackageStartupMessages({ library(ggplot2); library(parallel) })
B <- if (length(args) >= 2) as.integer(args[2]) else 1000L
d <- readRDS(DATA_FILE) %>% filter(split == "validation") %>% select(flight_id, FlightDate, ArrDel15)
reuse <- function(set, variant) {
  lr <- readRDS(file.path(LRO, sprintf("lr_%s.rds", set))); cal <- readRDS(file.path(CAL, sprintf("rf_cal_%s.rds", set)))$pred
  lr %>% select(flight_id, lr = p) %>% inner_join(cal %>% select(flight_id, rf_raw = p_raw, rf = p_platt), by = "flight_id") %>%
    mutate(variant = variant)
}
VARIANTS <- c("full", paste0("drop_", names(GROUPS)), paste0("only_", names(GROUPS)))
pr <- bind_rows(reuse("C_rot", "full"), reuse("C_base", "drop_rotation"),
                bind_rows(lapply(FIT_VARIANTS, function(v) readRDS(file.path(ABL, sprintf("%s.rds", v))))))
wide <- pr %>% pivot_longer(c(lr, rf_raw, rf), names_to = "model", values_to = "p") %>%
  mutate(key = paste(model, variant, sep = "|")) %>% select(flight_id, key, p) %>%
  pivot_wider(names_from = key, values_from = p) %>% inner_join(d, by = "flight_id") %>% arrange(FlightDate)
MODELS <- c("lr", "rf")
keys <- as.vector(outer(MODELS, VARIANTS, paste, sep = "|"))
stopifnot(all(keys %in% names(wide)), nrow(wide) == nrow(d), !anyNA(wide[keys]))
yv <- wide$ArrDel15; P <- as.matrix(wide[keys])

metric_vec <- function(idx) { y <- yv[idx]
  c(setNames(vapply(keys, function(k) average_precision(y, P[idx, k]), 0), paste0("AP|", keys)),
    setNames(vapply(keys, function(k) mean((P[idx, k] - y)^2), 0), paste0("Brier|", keys))) }
# contrasts: loss from dropping each group (full - drop) for AP and Brier (drop - full, so positive = worse without g)
ct <- expand_grid(metric = c("AP", "Brier"), model = MODELS, group = names(GROUPS))
contrast_values <- function(m) {
  full <- m[paste0(ct$metric, "|", ct$model, "|full")]; drop <- m[paste0(ct$metric, "|", ct$model, "|drop_", ct$group)]
  unname(ifelse(ct$metric == "AP", full - drop, drop - full))
}
days <- sort(unique(wide$FlightDate)); day_idx <- split(seq_along(yv), factor(wide$FlightDate, levels = days))
draw <- function(block) {
  if (block == 1) sel <- sample(seq_along(days), length(days), replace = TRUE) else {
    starts <- sample(seq_along(days), ceiling(length(days) / block), replace = TRUE)
    sel <- unlist(lapply(starts, function(s) ((s - 1 + 0:(block - 1)) %% length(days)) + 1))[seq_along(days)]
  }
  unlist(day_idx[sel], use.names = FALSE)
}
pm <- metric_vec(seq_along(yv)); point <- contrast_values(pm)
res <- bind_rows(lapply(c(1L, 7L), function(block) {
  reps <- do.call(rbind, mclapply(seq_len(B), function(b) {
    set.seed(30000 + 1000 * (block - 1) + b); contrast_values(metric_vec(draw(block))) }, mc.cores = max(1, min(4, detectCores()))))
  ct %>% mutate(loss = point, lo = apply(reps, 2, quantile, .025), hi = apply(reps, 2, quantile, .975), block_days = block)
})) %>% mutate(bootstrap_reps = B)
write_csv(res, file.path(OUT, "ablation_contrasts.csv"))
mt <- tibble(key = keys) %>% separate(key, c("model", "variant"), sep = "\\|", remove = FALSE) %>%
  mutate(n_predictors = vapply(variant, function(v) if (v == "full") length(FULL) else length(variant_vars(v)), 0L),
         AP = pm[paste0("AP|", key)], Brier = pm[paste0("Brier|", key)]) %>% select(-key)
write_csv(mt, file.path(OUT, "ablation_metrics.csv"))

make_fig(res, mt, mean(yv), nrow(wide))

f3 <- function(x) sprintf("%.3f", x); f4 <- function(x) sprintf("%.4f", x)
cell <- function(mo, v, col) mt[[col]][mt$model == mo & mt$variant == v]
ci <- function(me, mo, g, bl, f) { r <- res[res$metric == me & res$model == mo & res$group == g & res$block_days == bl, ]
  paste0(f(r$loss), " [", f(r$lo), ", ", f(r$hi), "]") }
sp <- function(x) sprintf("%+.3f", x); sp4 <- function(x) sprintf("%+.4f", x)
md <- c("# Grouped ablation of the clean predictors (2 h, regular rotations, validation May–Jun 2025)", "",
  sprintf("n = %s validation flights (delay rate %s = no-skill AP); reference = clean + rotation (%d predictors). RF Brier after Platt scaling (training OOB). %d bootstrap reps.",
          format(nrow(wide), big.mark = ","), f3(mean(yv)), length(FULL), B), "",
  "## AP and Brier by variant", "", "| Variant | Predictors | LR AP | RF AP | LR Brier | RF Brier |", "|---|---|---|---|---|---|",
  sapply(VARIANTS, function(v) sprintf("| %s | %d | %s | %s | %s | %s |", v, cell("lr", v, "n_predictors"),
    f3(cell("lr", v, "AP")), f3(cell("rf", v, "AP")), f4(cell("lr", v, "Brier")), f4(cell("rf", v, "Brier")))), "",
  "## Loss from removing each group [95% CI]: AP(full) − AP(without group); Brier(without group) − Brier(full). Positive = the group adds unique information.", "",
  "| Group | Model | AP loss (1-day) | AP loss (7-day) | Brier loss (1-day) | Brier loss (7-day) |", "|---|---|---|---|---|---|",
  unlist(lapply(names(GROUPS), function(g) sapply(MODELS, function(mo) paste0("| ", GROUP_LABEL[[g]], " | ", MODEL_LABEL[[mo]], " | ",
    ci("AP", mo, g, 1, sp), " | ", ci("AP", mo, g, 7, sp), " | ", ci("Brier", mo, g, 1, sp4), " | ", ci("Brier", mo, g, 7, sp4), " |")))))
writeLines(md, file.path(OUT, "ablation_results.md")); cat(md, sep = "\n")
