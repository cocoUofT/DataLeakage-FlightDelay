# Final study, step 7: uncertainty for the leakage-with-rotation results (2 h, regular rotations, validation).
#   Adds to step 6 (06_leakage_with_rotation.R), using its saved validation predictions (no refitting):
#     (a) Brier-score contrasts with bootstrap CIs, alongside the AP contrasts;
#     (b) 7-day circular moving-block bootstrap, alongside the 1-day block bootstrap.
#   Block draws follow scripts/05_evaluate_midway.R. The 1-day draws use the same seeds as step 6
#   (30000 + b), so the 1-day AP CIs reproduce leakage_gains.csv / gain_change.csv.
#   Contrasts, for AP and Brier: W - C and WO - C within each baseline (without / with rotation),
#   and the change in that gain (with rotation - without rotation).
#   Brier contrasts: negative = the leaky set has the lower (better) Brier score.
# Output: final/results/regular/leakage_rotation/{uncertainty_blocks.csv, uncertainty_blocks_results.md};
#         bootstrap replicates in final/data/boot_leakage_rotation_block{1,7}.rds (git-ignored)
# Run from the project root:
#   Rscript final/R/07_bootstrap_brier_blocks.R boot 1 [B]
#   Rscript final/R/07_bootstrap_brier_blocks.R boot 7 [B]
#   Rscript final/R/07_bootstrap_brier_blocks.R report
suppressPackageStartupMessages({ library(dplyr); library(tidyr); library(readr); library(parallel) })
source("final/R/final_helpers.R")
source("proposal/scripts/metrics.R")
args <- commandArgs(trailingOnly = TRUE)
POP <- "regular"
OUT <- file.path(pop_dir(POP), "leakage_rotation"); PRED <- file.path(OUT, "preds")
DATA_FILE <- file.path(FINAL_DATA, "leakage_rotation_h120.rds")
SETS <- c("C_base", "W_base", "WO_base", "C_rot", "W_rot", "WO_rot")
MODELS <- c("lr", "rf")
MODEL_LABEL <- c(lr = "Logistic regression", rf = "Random forest")

# ---- validation predictions, one column per model x set (as in step 6) ----
d <- readRDS(DATA_FILE) %>% filter(split == "validation") %>% select(flight_id, FlightDate, ArrDel15)
preds <- bind_rows(lapply(list.files(PRED, pattern = "^(lr|rf)_.*\\.rds$", full.names = TRUE), readRDS))
wide <- preds %>% mutate(key = paste(model, set, sep = "|")) %>% select(flight_id, key, p) %>%
  pivot_wider(names_from = key, values_from = p) %>% inner_join(d, by = "flight_id") %>% arrange(FlightDate)
keys <- as.vector(outer(MODELS, SETS, paste, sep = "|"))
stopifnot(all(keys %in% names(wide)), nrow(wide) == nrow(d), !anyNA(wide[keys]))
yv <- wide$ArrDel15; P <- as.matrix(wide[keys])
days <- sort(unique(wide$FlightDate))
day_idx <- split(seq_along(yv), factor(wide$FlightDate, levels = days))

metric_vec <- function(idx) {
  y <- yv[idx]
  c(setNames(vapply(keys, function(k) average_precision(y, P[idx, k]), 0), paste0("AP|", keys)),
    setNames(vapply(keys, function(k) calculate_brier_score(y, P[idx, k]), 0), paste0("Brier|", keys)))
}

# contrasts for one metric: gains within each baseline, then the change in gain
contr <- expand_grid(metric = c("AP", "Brier"), model = MODELS, leak = c("W", "WO"), baseline = c("base", "rot"))
chg <- expand_grid(metric = c("AP", "Brier"), model = MODELS, leak = c("W", "WO"))
contrast_values <- function(m) {
  g <- m[paste0(contr$metric, "|", contr$model, "|", contr$leak, "_", contr$baseline)] -
       m[paste0(contr$metric, "|", contr$model, "|C_", contr$baseline)]
  gk <- function(b) m[paste0(chg$metric, "|", chg$model, "|", chg$leak, "_", b)] - m[paste0(chg$metric, "|", chg$model, "|C_", b)]
  unname(c(g, gk("rot") - gk("base")))
}
contrast_table <- function() bind_rows(
  contr %>% mutate(contrast = paste0(leak, " - C"), type = "gain"),
  chg %>% mutate(baseline = "rot - base", contrast = paste0(leak, " - C"), type = "change"))

draw <- function(block) {   # block = 1: resample days; block = 7: circular moving 7-day blocks (as in midway)
  if (block == 1) sel <- sample(seq_along(days), length(days), replace = TRUE) else {
    starts <- sample(seq_along(days), ceiling(length(days) / block), replace = TRUE)
    sel <- unlist(lapply(starts, function(s) ((s - 1 + 0:(block - 1)) %% length(days)) + 1))[seq_along(days)]
  }
  unlist(day_idx[sel], use.names = FALSE)
}

if (args[1] == "boot") {
  block <- as.integer(args[2]); stopifnot(block %in% c(1L, 7L))
  B <- if (length(args) >= 3) as.integer(args[3]) else 1000L
  t0 <- Sys.time()
  reps <- do.call(rbind, mclapply(seq_len(B), function(b) {
    set.seed(30000 + 1000 * (block - 1) + b); contrast_values(metric_vec(draw(block)))
  }, mc.cores = max(1, min(4, detectCores()))))
  saveRDS(reps, file.path(FINAL_DATA, sprintf("boot_leakage_rotation_block%d.rds", block)))
  message("block ", block, ": ", B, " reps in ", round(difftime(Sys.time(), t0, units = "secs")), " s")
  quit(save = "no")
}

# ---- report ----
point_m <- metric_vec(seq_along(yv)); point <- contrast_values(point_m)
res <- bind_rows(lapply(c(1L, 7L), function(block) {
  reps <- readRDS(file.path(FINAL_DATA, sprintf("boot_leakage_rotation_block%d.rds", block)))
  contrast_table() %>% mutate(estimate = point, lo = apply(reps, 2, quantile, .025), hi = apply(reps, 2, quantile, .975),
                              block_days = block, bootstrap_reps = nrow(reps))
})) %>% select(type, metric, model, contrast, baseline, block_days, estimate, lo, hi, bootstrap_reps)
write_csv(res, file.path(OUT, "uncertainty_blocks.csv"))

# check: 1-day AP CIs reproduce step 6
old <- read_csv(file.path(OUT, "leakage_gains.csv"), show_col_types = FALSE)
chk <- res %>% filter(type == "gain", metric == "AP", block_days == 1) %>%
  inner_join(old %>% mutate(contrast = paste0(leak, " - C")), by = c("model", "contrast", "baseline"))
message("max |1-day AP CI difference vs step 6|: ", signif(max(abs(c(chk$lo - chk$ap_lo, chk$hi - chk$ap_hi))), 3))

f3 <- function(x) sprintf("%.3f", x); f4 <- function(x) sprintf("%+.3f", x)
ci <- function(r) { f <- if (r$metric == "Brier") function(x) sprintf("%+.4f", x) else f4   # Brier: 4 decimals
  paste0(f(r$estimate), " [", f(r$lo), ", ", f(r$hi), "]") }
get <- function(ty, me, mo, co, ba, bl) res[res$type == ty & res$metric == me & res$model == mo & res$contrast == co &
                                             res$baseline == ba & res$block_days == bl, ]
lvl <- function(me, mo, s) f3(point_m[[paste0(me, "|", mo, "|", s)]])
rows <- function(me) unlist(lapply(MODELS, function(mo) lapply(c("W - C", "WO - C"), function(co) {
  paste0("| ", MODEL_LABEL[[mo]], " | ", co, " | ",
         paste(sapply(c(1L, 7L), function(bl) paste(ci(get("gain", me, mo, co, "base", bl)), ci(get("gain", me, mo, co, "rot", bl)),
                                                    ci(get("change", me, mo, co, "rot - base", bl)), sep = " | ")), collapse = " | "), " |")
})))
hdr <- c("| Model | Contrast | Without rotation (1-day) | With rotation (1-day) | Change (1-day) | Without rotation (7-day) | With rotation (7-day) | Change (7-day) |",
         "|---|---|---|---|---|---|---|---|")
md <- c("# Uncertainty for the leakage-with-rotation results: Brier contrasts and 7-day blocks (2 h, regular rotations, validation May–Jun 2025)", "",
  sprintf("n = %s validation flights (delay rate %s, %d days), same predictions as step 6. %d bootstrap reps per block length; 7-day = circular moving blocks.",
          format(nrow(wide), big.mark = ","), f3(mean(yv)), length(days), res$bootstrap_reps[1]),
  sprintf("Constant-prediction Brier (validation delay rate): %s.", f3(mean((mean(yv) - yv)^2))), "",
  "## Point estimates", "", "| Model | Metric | C | W | WO | C + rotation | W + rotation | WO + rotation |", "|---|---|---|---|---|---|---|---|",
  unlist(lapply(MODELS, function(mo) sapply(c("AP", "Brier"), function(me)
    paste0("| ", MODEL_LABEL[[mo]], " | ", me, " | ", paste(sapply(SETS, function(s) lvl(me, mo, s)), collapse = " | "), " |")))), "",
  "## AP leakage gain [95% CI]", "", hdr, rows("AP"), "",
  "## Brier change, leaky − clean [95% CI] (negative = leaky set has the lower, better Brier)", "", hdr, rows("Brier"))
writeLines(md, file.path(OUT, "uncertainty_blocks_results.md")); cat(md, sep = "\n")
