# Final study, step 12: heterogeneity of leakage gain across the 10 hub airports (Origin).
#   Uses the saved 2 h validation predictions from step 6 (regular rotations, May-Jun 2025; no refitting).
#   Reads flight metadata (FlightDate, Origin, ArrDel15) directly from closed10/model_table_dev.csv.gz
#   so it runs standalone without needing git-ignored intermediate .rds files.
# Output: final/results/regular/leakage_rotation/
#   - airport_heterogeneity.csv
#   - airport_heterogeneity_results.md
#   - fig_airport_heterogeneity.png
# Run from the project root:
#   Rscript final/R/12_airport_heterogeneity.R [B]

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(readr)
  library(ggplot2)
  library(parallel)
})

source("final/R/final_helpers.R")
source("proposal/scripts/metrics.R")

args <- commandArgs(trailingOnly = TRUE)
B <- if (length(args) >= 1) as.integer(args[1]) else 1000L

POP <- "regular"
OUT <- file.path(pop_dir(POP), "leakage_rotation")
PRED <- file.path(OUT, "preds")

SETS <- c("C_base", "W_base", "WO_base", "C_rot", "W_rot", "WO_rot")
MODELS <- c("lr", "rf")
MODEL_LABEL <- c(lr = "Logistic regression", rf = "Random forest")

# 1. Load saved predictions from step 6 first, then join metadata by flight_id
# In test mode (final_helpers.R) the 2 h predictions and the flight metadata come from step 11
# (final/data/test/leak_horizon/), which holds the same six sets for the test evaluation.
TEST_MODE <- EVAL_SPLIT == "test"
if (TEST_MODE) {
  dir.create(OUT, recursive = TRUE, showWarnings = FALSE)
  WD <- file.path(FINAL_DATA, "leak_horizon")
  preds <- bind_rows(lapply(SETS, function(s) {
    p <- readRDS(file.path(WD, sprintf("pred_h120_%s.rds", s)))
    bind_rows(tibble(flight_id = p$flight_id, model = "lr", set = s, p = p$lr),
              tibble(flight_id = p$flight_id, model = "rf", set = s, p = p$rf))
  }))
} else {
  preds <- bind_rows(lapply(list.files(PRED, pattern = "^(lr|rf)_.*\\.rds$", full.names = TRUE), readRDS))
}
stopifnot(nrow(preds) > 0)

wide_preds <- preds %>%
  mutate(key = paste(model, set, sep = "|")) %>%
  select(flight_id, key, p) %>%
  pivot_wider(names_from = key, values_from = p)

meta <- if (TEST_MODE) {
  readRDS(file.path(WD, "data_h120.rds")) %>% filter(split == "test") %>%
    transmute(flight_id, FlightDate, Origin = as.character(Origin), ArrDel15)
} else {
  read_csv(
    file.path(CLOSED10, "model_table_dev.csv.gz"),
    col_select = c("flight_id", "FlightDate", "Origin", "ArrDel15"),
    show_col_types = FALSE
  ) %>%
    filter(flight_id %in% wide_preds$flight_id) %>%
    mutate(Origin = as.character(Origin))
}

wide <- wide_preds %>%
  inner_join(meta, by = "flight_id") %>%
  arrange(FlightDate, Origin, flight_id)

keys <- as.vector(outer(MODELS, SETS, paste, sep = "|"))
stopifnot(all(keys %in% names(wide)), nrow(wide) == nrow(wide_preds), !anyNA(wide[keys]))

airports <- sort(unique(wide$Origin))
days <- sort(unique(wide$FlightDate))

ap_rows <- split(seq_len(nrow(wide)), wide$Origin)
ap_day_idx <- lapply(airports, function(ap) {
  rows <- ap_rows[[ap]]
  split(rows, factor(wide$FlightDate[rows], levels = days))
})
names(ap_day_idx) <- airports

yv <- wide$ArrDel15
P <- as.matrix(wide[keys])

contr <- expand_grid(model = MODELS, leak = c("W", "WO"), baseline = c("base", "rot"))

airport_gains <- function(idx) {
  y <- yv[idx]
  a <- vapply(keys, function(k) average_precision(y, P[idx, k]), 0)
  g <- a[paste0(contr$model, "|", contr$leak, "_", contr$baseline)] -
    a[paste0(contr$model, "|C_", contr$baseline)]
  unname(g)
}

point_list <- lapply(airports, function(ap) {
  contr %>%
    mutate(
      Origin = ap,
      n_flights = length(ap_rows[[ap]]),
      delay_rate = mean(yv[ap_rows[[ap]]]),
      ap_clean = vapply(paste0(model, "|C_", baseline), function(k) average_precision(yv[ap_rows[[ap]]], P[ap_rows[[ap]], k]), 0),
      ap_gain = airport_gains(ap_rows[[ap]])
    )
})
point_df <- bind_rows(point_list)

# 2. Paired 1-day block bootstrap across all 10 airports simultaneously
t0 <- Sys.time()
n_cores <- max(1L, min(4L, detectCores()))
boot_list <- mclapply(seq_len(B), function(b) {
  set.seed(30000 + b)
  sel_days <- sample(seq_along(days), length(days), replace = TRUE)
  vapply(airports, function(ap) {
    idx <- unlist(ap_day_idx[[ap]][sel_days], use.names = FALSE)
    airport_gains(idx)
  }, numeric(nrow(contr)))
}, mc.cores = n_cores)

boot_arr <- simplify2array(boot_list)
message("Airport bootstrap (", length(airports), " airports, ", B, " reps) finished in ",
        round(difftime(Sys.time(), t0, units = "secs")), " s")

res_all <- bind_rows(lapply(seq_along(airports), function(j) {
  ap <- airports[j]
  mat <- boot_arr[, j, , drop = FALSE]
  dim(mat) <- c(nrow(contr), B)
  point_df %>%
    filter(Origin == ap) %>%
    mutate(
      ap_lo = apply(mat, 1, quantile, 0.025),
      ap_hi = apply(mat, 1, quantile, 0.975)
    )
})) %>%
  select(Origin, n_flights, delay_rate, model, baseline, leak, ap_clean, ap_gain, ap_lo, ap_hi)

write_csv(res_all, file.path(OUT, "airport_heterogeneity.csv"))

# 3. Figure: Main clean model (with rotation) across the 10 hub airports
ap_order <- res_all %>%
  filter(baseline == "rot", model == "lr", leak == "WO") %>%
  arrange(ap_gain) %>%
  pull(Origin)

LEAK_LABEL <- c(
  W  = "Weather Leakage:\nAP(W) − AP(C)",
  WO = "Weather + Operational Leakage:\nAP(WO) − AP(C)"
)

fig_df <- res_all %>%
  filter(baseline == "rot") %>%
  mutate(
    Origin = factor(Origin, levels = ap_order),
    model = factor(MODEL_LABEL[model], levels = MODEL_LABEL),
    leak = factor(LEAK_LABEL[leak], levels = LEAK_LABEL)
  )

pooled <- (if (TEST_MODE) read_csv(file.path(pop_dir(POP), "leakage_horizon", "contrasts.csv"), show_col_types = FALSE) %>%
             filter(metric == "AP", horizon == 120, block_days == 1, baseline != "change") %>% rename(ap_gain = estimate) else
             read_csv(file.path(OUT, "leakage_gains.csv"), show_col_types = FALSE)) %>%
  filter(baseline == "rot") %>%
  mutate(
    model = factor(MODEL_LABEL[model], levels = MODEL_LABEL),
    leak = factor(LEAK_LABEL[leak], levels = LEAK_LABEL)
  )

theme_viz <- theme_bw(base_size = 13, base_family = "serif") +
  theme(
    panel.grid.minor = element_blank(),
    panel.grid.major = element_line(color = "#e6e5e1", linewidth = 0.4),
    axis.text = element_text(color = "black"),
    axis.title = element_text(color = "black", face = "bold"),
    strip.text = element_text(face = "bold", size = 12),
    strip.background = element_rect(fill = "#f7f7f7", color = "black", linewidth = 0.5),
    legend.position = "bottom",
    legend.title = element_blank(),
    plot.title = element_text(hjust = 0.5, face = "bold", size = 14),
    plot.subtitle = element_text(hjust = 0.5, size = 11, color = "#333333"),
    panel.border = element_rect(color = "black", linewidth = 0.8)
  )

pd <- position_dodge(width = 0.55)
MODEL_COL <- setNames(c("#2a78d6", "#1baf7a"), MODEL_LABEL)

# equal-span panels (same scale, different starting points), as in 10_fig_main_leakage.R:
# the weather panel starts just below its lowest CI bound, the operational panel likewise
STEP <- 0.05
w_lab <- LEAK_LABEL[["W"]]; wo_lab <- LEAK_LABEL[["WO"]]
start_of <- function(lab) floor((min(fig_df$ap_lo[fig_df$leak == lab]) - STEP / 2) / STEP) * STEP
need_of <- function(lab) ceiling((max(fig_df$ap_hi[fig_df$leak == lab]) - start_of(lab)) / STEP + 1e-9) * STEP
SPAN <- max(0.30, need_of(w_lab), need_of(wo_lab))   # one span for both panels; 0.30 unless an interval needs more
lims <- data.frame(leak = factor(rep(LEAK_LABEL, each = 2), levels = LEAK_LABEL),
                   x = round(c(start_of(w_lab), start_of(w_lab) + SPAN, start_of(wo_lab), start_of(wo_lab) + SPAN), 10))
stopifnot(max(fig_df$ap_hi[fig_df$leak == w_lab]) < lims$x[2], max(fig_df$ap_hi[fig_df$leak == wo_lab]) < lims$x[4])

p <- ggplot(fig_df, aes(x = ap_gain, y = Origin, color = model)) +
  geom_blank(data = lims, aes(x = x), inherit.aes = FALSE) +
  geom_vline(
    data = data.frame(leak = factor(LEAK_LABEL[["W"]], levels = LEAK_LABEL), x = 0),
    aes(xintercept = x), color = "#737373", linetype = "dashed", linewidth = 0.6
  ) +
  geom_vline(
    data = pooled,
    aes(xintercept = ap_gain, color = model),
    linetype = "dotted", linewidth = 0.7, alpha = 0.8, show.legend = FALSE
  ) +
  geom_errorbar(aes(xmin = ap_lo, xmax = ap_hi), orientation = "y", width = 0.25, linewidth = 0.8, position = pd) +
  geom_point(size = 2.6, position = pd) +
  facet_wrap(~ leak, scales = "free_x", ncol = 2) +
  scale_color_manual(values = MODEL_COL, breaks = unname(MODEL_LABEL)) +
  scale_x_continuous(breaks = round(seq(-1, 1, by = STEP), 10), expand = c(0, 0)) +
  labs(
    x = "Apparent Gain in Average Precision (95% CI)",
    y = "Origin Hub Airport",
    title = "Apparent Leakage Gain Across the 10 U.S. Hub Airports",
    subtitle = sprintf(
      "Clean model includes rotation; prediction 2 h before departure; %s (total n = %s). Dotted = pooled gain. Both panels share one scale.",
      EVAL_LABEL, format(nrow(wide), big.mark = ",")
    )
  ) +
  theme_viz +
  theme(panel.spacing.x = unit(1.8, "lines"), plot.margin = margin(10, 18, 10, 10))

ggsave(file.path(OUT, "fig_airport_heterogeneity.png"), p, width = 10.5, height = 5.6, dpi = 300, bg = "white")

# 4. Markdown summary table
f3 <- function(x) sprintf("%.3f", x)
f4 <- function(x) sprintf("%+.3f", x)
fmt_ci <- function(df) sprintf("%s [%s, %s]", f4(df$ap_gain), f4(df$ap_lo), f4(df$ap_hi))

rot_tbl <- res_all %>% filter(baseline == "rot")
ap_meta <- rot_tbl %>% distinct(Origin, n_flights, delay_rate) %>% arrange(match(Origin, rev(ap_order)))

rows <- vapply(ap_meta$Origin, function(ap) {
  m <- ap_meta[ap_meta$Origin == ap, ]
  sub <- rot_tbl[rot_tbl$Origin == ap, ]
  c_lr <- f3(sub$ap_clean[sub$model == "lr" & sub$leak == "W"])
  c_rf <- f3(sub$ap_clean[sub$model == "rf" & sub$leak == "W"])
  w_lr <- fmt_ci(sub[sub$model == "lr" & sub$leak == "W", ])
  w_rf <- fmt_ci(sub[sub$model == "rf" & sub$leak == "W", ])
  wo_lr <- fmt_ci(sub[sub$model == "lr" & sub$leak == "WO", ])
  wo_rf <- fmt_ci(sub[sub$model == "rf" & sub$leak == "WO", ])
  paste0("| ", ap, " | ", format(m$n_flights, big.mark = ","), " | ", f3(m$delay_rate),
         " | ", c_lr, " / ", c_rf, " | ", w_lr, " | ", w_rf, " | ", wo_lr, " | ", wo_rf, " |")
}, character(1))

md <- c(
  sprintf("# Heterogeneity of leakage gain across the 10 hub airports (2 h, clean model with rotation, %s)", EVAL_LABEL),
  "",
  sprintf("Total evaluation flights: n = %s across %d origin airports. Paired 1-day block bootstrap (%d reps).",
          format(nrow(wide), big.mark = ","), length(airports), B),
  "",
  "| Origin | Flights | Delay rate | Clean AP (LR / RF) | W − C (LR) | W − C (RF) | WO − C (LR) | WO − C (RF) |",
  "|---|---:|---:|---:|---|---|---|---|",
  rows
)

writeLines(md, file.path(OUT, "airport_heterogeneity_results.md"))
cat(md, sep = "\n")
