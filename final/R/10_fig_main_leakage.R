# Final study, step 10: leakage-gain figures at 2 h (regular rotations, validation May–Jun 2025), in the style of
#   results/midway/fig_leakage_gain.png: the two panels (weather; weather + operational) have the SAME x-axis span
#   (same scale), with different start points, so interval widths and distances are comparable across panels.
#   Reads step 6's leakage_gains.csv (1-day block bootstrap 95% CIs); no refitting.
#   fig_leakage_gain_main.png : clean model with rotation (main result)
#   fig_leakage_gain_both.png : clean model with and without rotation
# Output: final/results/regular/leakage_rotation/fig_leakage_gain_{main,both}.png
# Run from the project root: Rscript final/R/10_fig_main_leakage.R
#   In test mode (final_helpers.R) the gains are read from step 11's contrasts.csv at 2 h and the figures go to
#   final/results_test/regular/leakage_rotation/.
suppressPackageStartupMessages({ library(dplyr); library(readr); library(ggplot2) })
source("final/R/final_helpers.R")
OUT <- file.path(pop_dir("regular"), "leakage_rotation")
dir.create(OUT, recursive = TRUE, showWarnings = FALSE)
if (EVAL_SPLIT == "test") {   # test mode: the 2 h gains come from step 11 (same contrasts, same bootstrap draws)
  g_all <- read_csv(file.path(pop_dir("regular"), "leakage_horizon", "contrasts.csv"), show_col_types = FALSE) %>%
    filter(metric == "AP", horizon == 120, block_days == 1, baseline != "change") %>%
    transmute(model, leak, baseline, ap_gain = estimate, ap_lo = lo, ap_hi = hi)
  n <- sum(readRDS(file.path(FINAL_DATA, "leak_horizon", "data_h120.rds"))$split == "test")
} else {
  g_all <- read_csv(file.path(OUT, "leakage_gains.csv"), show_col_types = FALSE)
  n <- nrow(readRDS(file.path(FINAL_DATA, "leakage_rotation_h120.rds")) %>% filter(split == "validation"))
}
# x-axis span of each figure (the same in both panels); the test gains need a slightly wider span
SPAN_MAIN <- if (EVAL_SPLIT == "test") 0.14 else 0.12
SPAN_BOTH <- if (EVAL_SPLIT == "test") 0.35 else 0.30
MODEL_LABEL <- c(lr = "Logistic regression", rf = "Random forest")
LEAK_LABEL <- c(W = "Weather Leakage:\nAP(W) − AP(C)", WO = "Weather + Operational Leakage:\nAP(WO) − AP(C)")
BASE_LABEL <- c(base = "Clean model without rotation", rot = "Clean model with aircraft rotation")
theme_viz <- theme_bw(base_size = 13, base_family = "serif") +
  theme(panel.grid.minor = element_blank(), panel.grid.major = element_line(color = "#e6e5e1", linewidth = 0.4),
        axis.text = element_text(color = "black"), axis.title = element_text(color = "black", face = "bold"),
        strip.text = element_text(face = "bold", size = 12),
        strip.background = element_rect(fill = "#f7f7f7", color = "black", linewidth = 0.5),
        legend.position = "bottom", legend.title = element_blank(),
        plot.title = element_text(hjust = 0.5, face = "bold", size = 14),
        plot.subtitle = element_text(hjust = 0.5, size = 11, color = "#333333"),
        panel.border = element_rect(color = "black", linewidth = 0.8))

# equal-span panels: weather panel starts at 0, operational panel starts just below its lowest CI bound
leak_fig <- function(g, span, step, color_var, colors, subtitle, dodge = 0) {
  fig <- g %>% mutate(model = factor(MODEL_LABEL[model], levels = rev(MODEL_LABEL)),
                      leak = factor(LEAK_LABEL[leak], levels = LEAK_LABEL),
                      base = factor(BASE_LABEL[baseline], levels = BASE_LABEL))
  wo <- fig$leak == LEAK_LABEL[["WO"]]
  wo_lo <- floor((min(fig$ap_lo[wo]) - step / 2) / step) * step
  stopifnot(max(fig$ap_hi[!wo]) < span, max(fig$ap_hi[wo]) < wo_lo + span)
  lims <- data.frame(leak = factor(rep(LEAK_LABEL, each = 2), levels = LEAK_LABEL), x = round(c(0, span, wo_lo, wo_lo + span), 10))
  pd <- position_dodge(width = dodge)
  ggplot(fig, aes(ap_gain, model, color = .data[[color_var]])) +
    geom_blank(data = lims, aes(x = x), inherit.aes = FALSE) +
    geom_vline(data = data.frame(leak = factor(LEAK_LABEL[["W"]], levels = LEAK_LABEL), x = 0),
               aes(xintercept = x), color = "#737373", linetype = "dashed", linewidth = 0.6) +
    geom_errorbar(aes(xmin = ap_lo, xmax = ap_hi), orientation = "y", width = 0.2, linewidth = 0.9, position = pd) +
    geom_point(size = 3, position = pd) +
    facet_wrap(~ leak, scales = "free_x", ncol = 2) +
    scale_x_continuous(breaks = round(seq(0, 1, by = step), 10), expand = c(0, 0)) +
    scale_color_manual(values = colors, breaks = names(colors), guide = if (color_var == "model") "none" else "legend") +
    labs(x = "Apparent Gain in Average Precision (95% CI)", y = NULL,
         title = "Apparent Performance Gain by Information Leakage Condition", subtitle = subtitle) +
    theme_viz + theme(panel.spacing.x = unit(2, "lines"), plot.margin = margin(10, 18, 10, 10))
}
sub_main <- sprintf("Clean model includes aircraft rotation; prediction 2 h before departure; %s (n = %s).", EVAL_LABEL, format(n, big.mark = ","))
p1 <- leak_fig(g_all %>% filter(baseline == "rot"), span = SPAN_MAIN, step = 0.02, color_var = "model",
               colors = setNames(c("#2a78d6", "#1baf7a"), MODEL_LABEL), subtitle = sub_main)
ggsave(file.path(OUT, "fig_leakage_gain_main.png"), p1, width = 9.5, height = 3.8, dpi = 300, bg = "white")
sub_both <- sprintf("Prediction 2 h before departure; regular-rotation flights, %s (n = %s).", EVAL_LABEL, format(n, big.mark = ","))
p2 <- leak_fig(g_all, span = SPAN_BOTH, step = 0.05, color_var = "base", colors = setNames(c("#8c8b87", "#2a78d6"), BASE_LABEL),
               subtitle = sub_both, dodge = 0.5)
ggsave(file.path(OUT, "fig_leakage_gain_both.png"), p2, width = 10, height = 4.6, dpi = 270, bg = "white")
