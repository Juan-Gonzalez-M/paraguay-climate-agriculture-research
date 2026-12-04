#!/usr/bin/env Rscript
# Writes paper/numbers.tex (LaTeX macros) and paper/tables/*.tex from results/tables/.
# Every number quoted in paper/note.tex and slides/slides.tex comes from here.
# Usage (from the project root):  Rscript paper/make_numbers.R [results_dir]
# Base R only. The script stops if a qualitative claim made in the text is no
# longer supported by the results, so that the prose is revised, not the data.

args <- commandArgs(trailingOnly = TRUE)
file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
paper_dir <- if (length(file_arg)) dirname(normalizePath(sub("^--file=", "", file_arg[[1]]))) else normalizePath("paper")
repo_dir <- dirname(paper_dir)
results_dir <- normalizePath(if (length(args)) args[[1]] else file.path(repo_dir, "results"), mustWork = TRUE)
tab_in <- file.path(results_dir, "tables")
tab_out <- file.path(paper_dir, "tables")
dir.create(tab_out, showWarnings = FALSE)

rd <- function(f) {
  p <- file.path(tab_in, f)
  if (!file.exists(p)) stop("Missing results table: ", p)
  utils::read.csv(p, check.names = FALSE, stringsAsFactors = FALSE)
}
as_lgl <- function(x) if (is.logical(x)) x else toupper(as.character(x)) %in% c("TRUE", "T", "1")

ms <- rd("metrics_summary.csv")
se <- rd("sensitivity_excl_2021_22.csv")
sc <- rd("season_classification.csv")
cal <- rd("contract_calibration.csv")
par <- rd("contract_parameters.csv")
sup <- rd("department_support.csv")
pan <- rd("evaluation_panel.csv")
mbs <- rd("metrics_by_season.csv")
sc$is_bad <- as_lgl(sc$is_bad)
sup$included <- as_lgl(sup$included)
pan$bad_season <- as_lgl(pan$bad_season)

# ---- formatting -----------------------------------------------------------
neg <- function(s) sub("^-", "\\\\ensuremath{-}", s)
f2 <- function(x) neg(sprintf("%.2f", x))   # levels, in % of the unit sum insured
f1 <- function(x) neg(sprintf("%.1f", x))   # shares / reductions in per cent
f0 <- function(x) neg(sprintf("%.0f", x))
f1s <- function(x) neg(sprintf("%+.1f", x))  # signed changes in per cent
ftot <- function(x) if (abs(x - round(x)) < 1e-9) f0(x) else f2(x)
season_label <- function(c) paste0(c, "/", substr(as.character(c + 1L), 3L, 4L))
and_list <- function(x) if (length(x) <= 1) x else paste0(paste(x[-length(x)], collapse = ", "), " and ", x[length(x)])

macros <- character()
def <- function(name, value) {
  stopifnot(grepl("^[A-Za-z]+$", name), length(value) == 1L, !is.na(value))
  if (name %in% names(macros)) stop("Duplicate macro: ", name)
  macros[[name]] <<- as.character(value)
}
claim <- function(ok, text) if (!isTRUE(ok)) stop("Claim no longer supported by results/: ", text, call. = FALSE)

# ---- identifiers ----------------------------------------------------------
contracts <- c(None = "no_cover", Rain = "rain_dec_feb", NDVI = "ndvi_nov_jan", Comb = "combined_15_15")
indexed <- contracts[-1]
# One label per contract everywhere (text, tables, figure, slides); the index
# windows are stated in the text.
labels <- c(no_cover = "No cover", rain_dec_feb = "Rain", ndvi_nov_jan = "NDVI", combined_15_15 = "Combined")
universes <- list(All = list(t = ms, u = "all"), Bad = list(t = ms, u = "bad"),
                  AllExcl = list(t = se, u = "all_excl_2021_22"), BadExcl = list(t = se, u = "bad_excl_2021_22"))
get <- function(U, C, col) {
  t <- universes[[U]]$t
  v <- t[t$universe == universes[[U]]$u & t$contract == contracts[[C]], col]
  if (length(v) != 1L) stop("Expected one row for ", U, "/", C, "/", col)
  v
}

# ---- summary metrics: \<Metric><Universe><Contract> ------------------------
metric_fmt <- list(Loss = c("mean_loss_pct", "f2"), Pay = c("mean_payout_pct", "f2"),
  Uncov = c("mean_uncovered_loss_pct", "f2"), RedSq = c("reduction_E_L2_pct", "f1"),
  RMSE = c("rmse_payout_minus_loss_pct", "f2"), PayZero = c("mean_payout_no_loss_pct", "f2"),
  PayZeroTot = c("total_payout_no_loss", "ftot"), TailLoss = c("tail_loss_total", "f1"),
  TailUncov = c("tail_uncovered_loss_total", "f1"), TailShare = c("tail_uncovered_share_pct", "f1"))
for (U in names(universes)) for (C in names(contracts)) for (M in names(metric_fmt)) {
  def(paste0(M, U, C), do.call(metric_fmt[[M]][2], list(get(U, C, metric_fmt[[M]][1]))))
}
for (U in names(universes)) {
  def(paste0("NObs", U), f0(get(U, "None", "n_dept_season")))
  def(paste0("NSeasons", U), f0(get(U, "None", "n_seasons")))
  # relative cut in mean uncovered loss versus no cover
  for (C in names(indexed)) def(paste0("UncovCut", U, C), f1(100 * (1 - get(U, C, "mean_uncovered_loss_pct") / get(U, "None", "mean_uncovered_loss_pct"))))
}
def("TailShareGapBad", f1(get("Bad", "Comb", "tail_uncovered_share_pct") - get("Bad", "NDVI", "tail_uncovered_share_pct")))
def("TailShareGapBadExcl", f1(get("BadExcl", "Comb", "tail_uncovered_share_pct") - get("BadExcl", "NDVI", "tail_uncovered_share_pct")))
def("UncovGapBadRainComb", f2(get("Bad", "Rain", "mean_uncovered_loss_pct") - get("Bad", "Comb", "mean_uncovered_loss_pct")))
def("UncovGapBadNDVIComb", f2(get("Bad", "NDVI", "mean_uncovered_loss_pct") - get("Bad", "Comb", "mean_uncovered_loss_pct")))

# ---- design parameters ------------------------------------------------------
pv <- function(p) { v <- par$value[par$parameter == p]; if (length(v) != 1L) stop("Missing parameter ", p); as.numeric(v) }
def("TrainStart", season_label(pv("train_start"))); def("TrainEnd", season_label(pv("train_end")))
def("EvalStart", season_label(pv("eval_start"))); def("EvalEnd", season_label(pv("eval_end")))
def("NTrainSeasons", f0(pv("train_end") - pv("train_start") + 1))
def("NEvalSeasons", f0(pv("eval_end") - pv("eval_start") + 1))
q <- pv("trigger_quantile")
def("TriggerQuantile", if (abs(q - 1/3) < 1e-9) "1/3" else sprintf("%.3f", q))
def("RainThrZ", f2(pv("rain_threshold_z"))); def("NDVIThrZ", f2(pv("ndvi_threshold_z")))
budget <- pv("target_mean_budget"); def("Budget", ftot(budget))
# Design constants of the pre-specified contract (checked against results below).
bad_threshold <- 10; tail_threshold <- 20; gross_single <- 30; gross_comb <- 15
def("BadThreshold", f0(bad_threshold)); def("TailThreshold", f0(tail_threshold))
def("GrossSingle", f0(gross_single)); def("GrossComb", f0(gross_comb))

for (C in names(indexed)) {
  r <- cal[cal$contract == indexed[[C]], ]
  if (nrow(r) != 1L) stop("Calibration row missing for ", indexed[[C]])
  def(paste0("Scale", C), f2(r$budget_scale)); def(paste0("TrainPay", C), f2(r$target_mean_payout))
  def(paste0("GrossTrain", C), f2(r$mean_gross_payout_train)); def(paste0("MaxPay", C), ftot(r$max_normalized_payout))
  claim(abs(r$target_mean_payout - budget) < 1e-9, paste("training mean payout equals the budget for", C))
  gross <- if (C == "Comb") 2 * gross_comb else gross_single
  claim(abs(r$max_normalized_payout / r$budget_scale - gross) < 1e-9, paste("gross payout schedule matches design constants for", C))
}
# With pooled terciles the three scaling constants coincide; the text says so once.
scales_all <- cal$budget_scale[match(indexed, cal$contract)]
claim(diff(range(scales_all)) < 1e-9, "the three budget scaling constants are equal")
def("ScaleCommon", ftot(scales_all[[1]]))

# ---- support and sample ---------------------------------------------------------
inc <- sup[sup$included, ]; exc <- sup[!sup$included, ]
def("NDeptIncluded", f0(nrow(inc))); def("NDeptCandidates", f0(nrow(sup))); def("NDeptExcluded", f0(nrow(exc)))
def("DeptExcludedList", and_list(sort(exc$geo_id)))
def("NTrainObs", f0(sum(inc$n_valid_train)))
claim(all(inc$n_valid_train == pv("train_end") - pv("train_start") + 1), "included departments have complete training history")
claim(get("All", "None", "n_dept_season") == nrow(inc) * (pv("eval_end") - pv("eval_start") + 1), "evaluation panel is balanced")

# ---- seasons --------------------------------------------------------------------------
sc <- sc[order(sc$season_start), ]
claim(all(sc$is_bad == (sc$weighted_mean_loss_pct >= bad_threshold)), "bad seasons are those with area-weighted mean loss >= threshold")
bad_labels <- sc$season_label[sc$is_bad]
def("NBadSeasons", f0(length(bad_labels))); def("BadSeasonList", and_list(bad_labels))
w <- which.max(sc$weighted_mean_loss_pct)
def("WorstSeason", sc$season_label[w]); def("WorstSeasonLoss", f1(sc$weighted_mean_loss_pct[w]))
claim(sc$season_label[w] == "2021/22", "2021/22 is the worst evaluation season (motivates the sensitivity)")
def("NZeroLossSeasons", f0(sum(sc$weighted_mean_loss_pct == 0)))
claim(get("Bad", "None", "n_seasons") == length(bad_labels), "bad-season universe matches classification")

# ---- panel-derived counts (basis-risk description) ---------------------------------
for (U in c("All", "Bad")) {
  p <- pan[pan$contract == "no_cover", ]
  if (U == "Bad") p <- p[p$bad_season, ]
  def(paste0("NZeroLoss", U), f0(sum(p$loss_pct == 0)))
  def(paste0("NTail", U), f0(sum(p$loss_pct >= tail_threshold)))
  claim(abs(sum(p$loss_pct[p$loss_pct >= tail_threshold]) - get(U, "None", "tail_loss_total")) < 1e-6, "tail threshold matches results")
  for (C in names(indexed)) {
    z <- pan[pan$contract == indexed[[C]], ]
    if (U == "Bad") z <- z[z$bad_season, ]
    def(paste0("NPaidZeroLoss", U, C), f0(sum(z$loss_pct == 0 & z$payout_pct > 0)))
    def(paste0("NTailUnpaid", U, C), f0(sum(z$loss_pct >= tail_threshold & z$payout_pct == 0)))
  }
}

# Worst season: does every contract pay its maximum to every department?
ws <- sc$season_start[w]
wz <- pan[pan$season_start == ws & pan$contract %in% indexed, ]
max_pay <- max(cal$max_normalized_payout)
def("NDeptWorst", f0(length(unique(wz$geo_id))))
def("NWorstMaxPaidAll", f0(sum(tapply(wz$payout_pct, wz$geo_id, function(v) all(abs(v - max_pay) < 1e-9)))))
claim(all(abs(wz$payout_pct - max_pay) < 1e-9), "in the worst season every contract pays its maximum to every department (cap binds)")

# Tail observations left entirely unpaid, bad seasons: combined fewest.
claim(as.numeric(macros[["NTailUnpaidBadComb"]]) < min(as.numeric(macros[["NTailUnpaidBadNDVI"]]), as.numeric(macros[["NTailUnpaidBadRain"]])),
      "combined leaves the fewest bad-season tail observations entirely unpaid")

# Fragility of the tail ranking: the tail is classified on the unrounded loss.
# The bad-season cell closest below the threshold, and what the tail metric
# would show if losses were rounded to one decimal before classification.
pb <- pan[pan$contract == "no_cover" & pan$bad_season & pan$loss_pct < tail_threshold, ]
near <- pb[which.max(pb$loss_pct), ]
def("TailNearLoss", sprintf("%.3f", near$loss_pct)); def("TailNearDept", near$geo_id); def("TailNearSeason", near$season_label)
tail_share_rounded <- function(k) {
  z <- pan[pan$contract == k & pan$bad_season, ]; t <- round(z$loss_pct, 1) >= tail_threshold
  c(n = sum(t), share = 100 * sum(z$uncovered_loss_pct[t]) / sum(z$loss_pct[t]))
}
tr <- lapply(indexed, tail_share_rounded)
def("NTailBadRound", f0(tr$Rain[["n"]]))
for (C in names(indexed)) def(paste0("TailShareBadRound", C), f1(tr[[C]][["share"]]))
claim(round(near$loss_pct, 1) >= tail_threshold && tr$Rain[["n"]] == as.numeric(macros[["NTailBad"]]) + 1,
      "rounding losses to one decimal adds exactly one cell (the one closest below the threshold) to the bad-season tail")
claim(tr$Comb[["share"]] < min(tr$NDVI[["share"]], tr$Rain[["share"]]),
      "with losses rounded before classification, combined leaves the smallest tail share uncovered (the tail order is fragile)")

# ---- qualitative claims made in the text ----------------------------------------------
B <- function(C, col) get("Bad", C, col); BE <- function(C, col) get("BadExcl", C, col)
claim(B("Comb", "mean_uncovered_loss_pct") < min(B("Rain", "mean_uncovered_loss_pct"), B("NDVI", "mean_uncovered_loss_pct")), "combined has the lowest mean uncovered loss in bad seasons")
claim(B("Rain", "mean_uncovered_loss_pct") < B("NDVI", "mean_uncovered_loss_pct"), "rain ranks second on the primary estimand")
claim(B("NDVI", "tail_uncovered_share_pct") < min(B("Comb", "tail_uncovered_share_pct"), B("Rain", "tail_uncovered_share_pct")), "NDVI leaves the smallest tail share uncovered in bad seasons")
claim(B("Comb", "tail_uncovered_share_pct") - B("NDVI", "tail_uncovered_share_pct") < 5, "the NDVI tail advantage is small (< 5 points)")
claim(B("Comb", "reduction_E_L2_pct") > max(B("Rain", "reduction_E_L2_pct"), B("NDVI", "reduction_E_L2_pct")), "combined has the largest reduction in E[L^2] in bad seasons")
claim(B("Comb", "rmse_payout_minus_loss_pct") < min(B("Rain", "rmse_payout_minus_loss_pct"), B("NDVI", "rmse_payout_minus_loss_pct")), "combined has the lowest RMSE in bad seasons")
claim(B("Rain", "mean_payout_pct") > B("Comb", "mean_payout_pct") && B("Comb", "mean_payout_pct") > B("NDVI", "mean_payout_pct"), "realized bad-season payouts order rain > combined > NDVI")
claim(B("Rain", "total_payout_no_loss") > B("Comb", "total_payout_no_loss") && B("Comb", "total_payout_no_loss") > B("NDVI", "total_payout_no_loss"), "payouts with zero loss order rain > combined > NDVI in bad seasons")
claim(BE("Comb", "mean_uncovered_loss_pct") < BE("Rain", "mean_uncovered_loss_pct") && BE("Rain", "mean_uncovered_loss_pct") < BE("NDVI", "mean_uncovered_loss_pct"), "sensitivity preserves the order combined < rain < NDVI")
claim(BE("NDVI", "tail_uncovered_share_pct") < BE("Comb", "tail_uncovered_share_pct"), "in the sensitivity NDVI still leaves a smaller tail share uncovered than combined")
claim(BE("Comb", "tail_uncovered_share_pct") - BE("NDVI", "tail_uncovered_share_pct") > B("Comb", "tail_uncovered_share_pct") - B("NDVI", "tail_uncovered_share_pct"), "the NDVI tail advantage widens in the sensitivity")
claim(get("All", "NDVI", "mean_uncovered_loss_pct") < get("All", "Rain", "mean_uncovered_loss_pct"), "over all seasons NDVI and rain swap places on mean uncovered loss")
claim(get("BadExcl", "None", "n_seasons") == length(bad_labels) - 1, "sensitivity removes exactly one bad season")
claim(get("All", "Comb", "mean_uncovered_loss_pct") < min(get("All", "Rain", "mean_uncovered_loss_pct"), get("All", "NDVI", "mean_uncovered_loss_pct")), "combined has the lowest mean uncovered loss over all evaluation seasons")
claim(all(sapply(names(indexed), function(C) abs(get("All", C, "mean_payout_pct") - budget) > 1e-9)), "realized evaluation payouts differ from the training budget")

# ---- post-hoc diagnostics (v1.1.0; not part of the pre-specified contract) ---------------
sb <- rd("sensitivity_loss_benchmark.csv")
al <- rd("mag_allocation_diagnostics.csv")
aa <- rd("mag_allocation_advantage.csv")
al$common_factor <- as_lgl(al$common_factor); al$exact_common_factor <- as_lgl(al$exact_common_factor)

# Loss benchmarks: \UncovBench<B><C>, \NBadBench<B>, \BadListBench<B>; area-weighted
# primary estimand under the pre-specified benchmark: \UncovWBad<C>.
bench <- c(Lin = "linear_trend", Mean = "train_mean", MeanFive = "train_mean_last5", Median = "train_median",
           TrendExDrought = "linear_trend_excl_drought")
bench_labels <- c(linear_trend = "Linear trend (pre-specified)", train_mean = "Training mean",
                  train_mean_last5 = "Mean of last 5 training seasons", train_median = "Training median",
                  linear_trend_excl_drought = "Linear trend without drought-marked seasons")
sbget <- function(B, C, col) {
  v <- sb[sb$benchmark == bench[[B]] & sb$contract == contracts[[C]], col]
  if (length(v) != 1L) stop("Expected one row for benchmark ", B, "/", C, "/", col)
  v
}
for (B in names(bench)) {
  def(paste0("NBadBench", B), f0(sbget(B, "None", "n_bad_seasons")))
  def(paste0("BadListBench", B), and_list(strsplit(sbget(B, "None", "bad_seasons"), "; ", fixed = TRUE)[[1]]))
  for (C in names(contracts)) def(paste0("UncovBench", B, C), f2(sbget(B, C, "mean_uncovered_loss_pct")))
}
for (C in names(contracts)) def(paste0("UncovWBad", C), f2(sbget("Lin", C, "area_weighted_mean_uncovered_loss_pct")))
# Combined margin over Rain under the two benchmarks that keep the ranking.
for (B in c("Median", "TrendExDrought")) def(paste0("GapBench", B, "RainComb"),
                                            f2(sbget(B, "Rain", "mean_uncovered_loss_pct") - sbget(B, "Comb", "mean_uncovered_loss_pct")))
def("DroughtSeasonsExcluded", and_list(strsplit(sbget("TrendExDrought", "None", "training_seasons_excluded"), "; ", fixed = TRUE)[[1]]))
for (C in names(contracts)) claim(abs(sbget("Lin", C, "mean_uncovered_loss_pct") - get("Bad", C, "mean_uncovered_loss_pct")) < 1e-9,
                                  paste("the linear-trend benchmark row reproduces the primary estimand for", C))
claim(sbget("Lin", "None", "n_bad_seasons") == length(bad_labels), "linear-trend benchmark has the frozen bad seasons")
tie <- function(B) diff(range(vapply(names(indexed), function(C) sbget(B, C, "mean_uncovered_loss_pct"), 0))) < 1e-9
claim(sbget("Mean", "None", "bad_seasons") == "2021/22" && tie("Mean"), "with the training mean only 2021/22 is bad and the three contracts tie")
claim(sbget("MeanFive", "None", "bad_seasons") == "2021/22" && tie("MeanFive"), "with the 5-season mean only 2021/22 is bad and the contracts tie")
for (B in c("Median", "TrendExDrought")) claim(sbget(B, "Comb", "mean_uncovered_loss_pct") < min(sbget(B, "Rain", "mean_uncovered_loss_pct"), sbget(B, "NDVI", "mean_uncovered_loss_pct")) &&
                                              sbget(B, "Rain", "mean_uncovered_loss_pct") < sbget(B, "NDVI", "mean_uncovered_loss_pct"),
                                              paste("under", B, "the order is combined < rain < NDVI"))
for (B in c("Median", "TrendExDrought")) claim(sbget(B, "None", "bad_seasons") == sbget("Median", "None", "bad_seasons") &&
                                              sbget(B, "None", "n_bad_seasons") == 2L && grepl(sc$season_label[w], sbget(B, "None", "bad_seasons"), fixed = TRUE),
                                              paste("under", B, "the bad seasons are the two of the median benchmark, including the worst season"))
claim(sbget("Lin", "NDVI", "area_weighted_mean_uncovered_loss_pct") < sbget("Lin", "Rain", "area_weighted_mean_uncovered_loss_pct") &&
      sbget("Lin", "Comb", "area_weighted_mean_uncovered_loss_pct") < sbget("Lin", "NDVI", "area_weighted_mean_uncovered_loss_pct"),
      "area-weighted, NDVI moves ahead of rain and combined stays lowest")
# Same benchmarks with the bad seasons held at the frozen classification (v1.1.1):
# \UncovFixMean<C> for the training mean.
sf <- rd("sensitivity_loss_benchmark_fixed_seasons.csv")
sfget <- function(B, C, col = "mean_uncovered_loss_pct") {
  v <- sf[sf$benchmark == bench[[B]] & sf$contract == contracts[[C]], col]
  if (length(v) != 1L) stop("Expected one fixed-season row for benchmark ", B, "/", C)
  v
}
for (C in names(indexed)) def(paste0("UncovFixMean", C), f2(sfget("Mean", C)))
claim(all(sf$bad_seasons == paste(bad_labels, collapse = "; ")), "the fixed-season sensitivity keeps the frozen bad seasons")
for (C in names(contracts)) claim(abs(sfget("Lin", C) - get("Bad", C, "mean_uncovered_loss_pct")) < 1e-9,
                                  paste("the fixed-season linear-trend row reproduces the primary estimand for", C))
for (B in setdiff(names(bench), "Lin")) claim(sfget(B, "Comb") < sfget(B, "Rain") && sfget(B, "NDVI") < sfget(B, "Rain"),
                                              paste("with fixed seasons under", B, "rain leaves the most uncovered loss"))
for (B in c("Mean", "MeanFive", "Median")) claim(sfget(B, "NDVI") < sfget(B, "Comb"),
                                                 paste("with fixed seasons under", B, "NDVI leaves the least uncovered loss"))
claim(sfget("TrendExDrought", "Comb") < sfget("TrendExDrought", "NDVI"), "with fixed seasons the drought-free trend keeps combined first")

# Jensen: the combined payout is the average of the two single-index payouts,
# and U = max(L - P, 0) is convex in P, so U_comb <= (U_rain + U_ndvi)/2 at
# every observation. The empirical content is the gap to the better single.
wide <- function(k) { z <- pan[pan$contract == k, ]; z[order(z$geo_id, z$season_start), ] }
pr <- wide("rain_dec_feb"); pn <- wide("ndvi_nov_jan"); pc <- wide("combined_15_15")
claim(identical(pr$geo_id, pc$geo_id) && identical(pn$season_start, pc$season_start), "aligned evaluation panel")
claim(max(abs(pc$payout_pct - (pr$payout_pct + pn$payout_pct) / 2)) < 1e-9, "the combined payout is the average of the two single-index payouts")
jg <- (pr$uncovered_loss_pct + pn$uncovered_loss_pct) / 2 - pc$uncovered_loss_pct
def("NJensenViolations", f0(sum(jg < -1e-9)))
claim(all(jg > -1e-9), "U_comb <= (U_rain + U_ndvi)/2 at every observation")
bb <- pc$bad_season
def("JensenGainBad", f2(mean(jg[bb])))
def("SingleGapBad", f2(abs(get("Bad", "NDVI", "mean_uncovered_loss_pct") - get("Bad", "Rain", "mean_uncovered_loss_pct"))))
# Identity: margin over Rain = averaging gain - (U_ndvi - U_rain)/2.
claim(abs(mean(jg[bb]) - (get("Bad", "NDVI", "mean_uncovered_loss_pct") - get("Bad", "Rain", "mean_uncovered_loss_pct")) / 2 -
          (get("Bad", "Rain", "mean_uncovered_loss_pct") - get("Bad", "Comb", "mean_uncovered_loss_pct"))) < 1e-9,
      "the margin over Rain equals the averaging gain minus half the gap between the single contracts")
claim(abs(get("Bad", "NDVI", "mean_uncovered_loss_pct") - get("Bad", "Rain", "mean_uncovered_loss_pct")) < 2 * mean(jg[bb]),
      "the gap between the single contracts is below twice the mean Jensen gain (combined beats the better single)")

# MAG construction: common-factor transitions and decomposition of the
# combined contract's advantage over rainfall.
tol <- unique(al$common_factor_tol); stopifnot(length(tol) == 1L)
def("CommonFactorTolPct", f0(100 * tol))
yl <- al[al$variable == "yield_kg_ha", ]; ar <- al[al$variable == "area_ha", ]
def("NTransitionsYield", f0(nrow(yl))); def("NCommonYield", f0(sum(yl$common_factor))); def("NCommonArea", f0(sum(ar$common_factor)))
def("NExactYield", f0(sum(yl$exact_common_factor))); def("NExactArea", f0(sum(ar$exact_common_factor)))
def("ExactYieldList", and_list(paste0(yl$from_season[yl$exact_common_factor], "--", yl$to_season[yl$exact_common_factor])))
sea <- aa[aa$level == "season", ]; mk <- aa[aa$level == "mark", ]
alloc_s <- sea$season_label[sea$mark == "inbound_common_factor"]
claim(length(alloc_s) == 2L, "two bad seasons are reached by a common-factor yield transition")
def("AllocSeasonList", and_list(alloc_s))
for (i in seq_along(alloc_s)) {
  r <- yl[yl$to_season == alloc_s[i], ]; L <- LETTERS[i]
  def(paste0("AllocSeason", L), alloc_s[i]); def(paste0("AllocFrom", L), r$from_season); def(paste0("AllocNDept", L), f0(r$n_departments))
  def(paste0("AllocChgMin", L), f1s(100 * (r$min_ratio - 1))); def(paste0("AllocChgMax", L), f1s(100 * (r$max_ratio - 1)))
}
share <- function(k) mk$share_of_advantage_pct[mk$mark == k]
def("AllocShare", f0(share("inbound_common_factor"))); def("FlagOneShare", f0(share("flag_1"))); def("RestShare", f0(share("rest")))
def("FlagOneSeasonList", and_list(strsplit(mk$season_label[mk$mark == "flag_1"], "; ", fixed = TRUE)[[1]]))
claim(abs(aa$advantage_contribution_pp[aa$level == "total"] - (get("Bad", "Rain", "mean_uncovered_loss_pct") - get("Bad", "Comb", "mean_uncovered_loss_pct"))) < 1e-9,
      "the decomposition adds up to the headline gap over rainfall")
claim(abs(share("rest")) < 1e-9 && mk$season_label[mk$mark == "rest"] == "2021/22", "the remaining bad season (2021/22) contributes nothing")

# Publisher marks in the MAG input (data/derived/mag_soy_department.csv, column
# `flag`, as published). The census mark "marca*" is attached to every cell of
# the two census campaigns; nothing here asserts how intercensal years were built.
mag_path <- file.path(repo_dir, "data", "derived", "mag_soy_department.csv")
if (!file.exists(mag_path)) stop("Missing MAG input: ", mag_path)
mag <- utils::read.csv(mag_path, check.names = FALSE, stringsAsFactors = FALSE)
mag$season_label <- sub("^([0-9]{4}/[0-9]{2}).*$", "\\1", mag$periodo_publicado)
mag$flag[is.na(mag$flag)] <- ""
cen <- mag[grepl("(^|; )marca\\*=", mag$flag), ]
cen_lab <- unique(regmatches(cen$flag, regexpr("marca\\*=[^;]*", cen$flag))); stopifnot(length(cen_lab) == 1L)
cen_s <- sort(unique(cen$season_label))
claim(all(table(cen$season_label) == table(mag$season_label)[cen_s]), "the census mark covers every cell of its campaigns")
def("CensusSeasonList", and_list(cen_s)); def("NCensusCells", f0(nrow(cen) / length(cen_s)))
def("CensusMark", sub("^marca\\*=", "", cen_lab))
eval_cen <- intersect(cen_s, sc$season_label)
claim(length(eval_cen) == 1L && eval_cen == macros[["WorstSeason"]] && eval_cen %in% bad_labels, "the only evaluation census campaign is the worst bad season")
def("EvalCensusSeason", eval_cen)
# Every bad season carries some mark: inbound common factor, "(1)" or census.
flag1_s <- strsplit(mk$season_label[mk$mark == "flag_1"], "; ", fixed = TRUE)[[1]]
claim(setequal(bad_labels, c(alloc_s, flag1_s, eval_cen)), "every bad season carries a mark (common factor, (1) or census)")
claim(abs(share("inbound_common_factor") + share("flag_1") - 100) < 1e-9, "all of the margin over Rain comes from seasons with a common-factor or (1) mark")
def("FlaggedShare", f0(share("inbound_common_factor") + share("flag_1")))
for (i in seq_along(alloc_s)) def(paste0("AllocShareSeason", LETTERS[i]), f0(sea$share_of_advantage_pct[sea$season_label == alloc_s[i]]))
# Inheritance in the second common-factor season: cross-department correlation of
# hypothetical losses with the previous (census) season.
nc <- pan[pan$contract == "no_cover", ]
lA <- nc[nc$season_label == alloc_s[2], ]; lB <- nc[nc$season_label == yl$from_season[yl$to_season == alloc_s[2]], ]
lB <- lB[match(lA$geo_id, lB$geo_id), ]
claim(identical(lB$season_label[1], eval_cen), "the second common-factor season follows the census season")
def("LossCorrInherit", f2(stats::cor(lA$loss_pct, lB$loss_pct)))
# Exact sign test on the seasons that contribute to the margin (one-sided).
contrib <- sea$advantage_contribution_pp[abs(sea$advantage_contribution_pp) > 1e-12]
claim(all(contrib > 0), "every contributing bad season favours Combined over Rain")
def("NContribSeasons", f0(length(contrib)))
def("SignTestP", sprintf("%.3f", stats::binom.test(sum(contrib > 0), length(contrib), alternative = "greater")$p.value))
# Common-factor counts at wider tolerances (relative range of the ratios).
tols <- c(One = 0.01, Two = 0.02, Five = 0.05)
ev_lab <- sc$season_label; tr_yl <- yl[yl$to_season_start <= pv("train_end"), ]
claim(abs(tol - tols[["One"]]) < 1e-12, "the reported tolerance is 1 per cent")
for (k in names(tols)) {
  def(paste0("TolPct", k), f0(100 * tols[[k]]))
  def(paste0("NCommonYieldTol", k), f0(sum(yl$dispersion_rel_range < tols[[k]])))
  def(paste0("NCommonTrainTol", k), f0(sum(tr_yl$dispersion_rel_range < tols[[k]])))
  def(paste0("NCommonEvalTol", k), f0(sum(yl$dispersion_rel_range < tols[[k]] & yl$to_season %in% ev_lab)))
}
def("NTrainTransitions", f0(nrow(tr_yl)))
ev_cf <- yl$to_season[yl$common_factor & yl$to_season %in% ev_lab]
clean_s <- setdiff(ev_lab, c(ev_cf, flag1_s, eval_cen))
def("NEvalUnmarked", f0(length(clean_s))); def("EvalUnmarkedList", and_list(clean_s))
claim(!any(clean_s %in% bad_labels), "no bad season is free of marks")
# Cumulative chains of consecutive common-factor yield transitions. A season
# reached by a run of flagged transitions is linked to the season before the
# run (its anchor); the cumulative ratio y(season)/y(anchor) is computed over
# the included departments, from the published input, for yield and area.
# Nothing here asserts how the publisher built the figures.
mag$season_start <- as.integer(substr(mag$season_label, 1L, 4L))
incl <- sup$geo_id[sup$included]
anchor_of <- function(s) { a <- s; while (any(yl$to_season_start == a & yl$common_factor)) a <- a - 1L; a }
chain_range <- function(var, from, to) {
  x <- mag[mag$variable == var & mag$id_geo %in% incl & is.finite(mag$valor) & mag$valor > 0, ]
  m <- merge(x[x$season_start == from, c("id_geo", "valor")], x[x$season_start == to, c("id_geo", "valor")], by = "id_geo")
  stopifnot(nrow(m) == length(incl)); r <- m$valor.y / m$valor.x
  100 * (max(r) / min(r) - 1)
}
ev_start <- sc$season_start
ev_noown <- ev_start[vapply(ev_start, anchor_of, 0L) != ev_start]
claim(setequal(season_label(ev_noown), ev_cf), "evaluation seasons that are not their own anchor are those reached by a flagged transition")
def("NEvalNoOwn", f0(length(ev_noown))); def("EvalNoOwnList", and_list(season_label(sort(ev_noown))))
ev_own <- setdiff(ev_start, ev_noown)
def("NEvalOwn", f0(length(ev_own))); def("EvalOwnList", and_list(season_label(sort(ev_own))))
# Chain A: the first common-factor bad season goes back to a training season.
sA <- as.integer(substr(alloc_s[1], 1L, 4L)); aA <- anchor_of(sA)
claim(aA <= pv("train_end"), "the first common-factor bad season is anchored in a training season")
def("ChainAnchorA", season_label(aA)); def("ChainNStepsA", f0(sA - aA))
def("ChainYieldRangeA", sprintf("%.3f", chain_range("soja_rendimiento", aA, sA)))
def("ChainAreaRangeA", f2(chain_range("soja_superficie", aA, sA)))
claim(all(ar$common_factor[ar$to_season_start %in% (aA + 1L):sA]), "area transitions along chain A are all flagged")
claim(chain_range("soja_rendimiento", aA, sA) < 100 * tol, "the cumulative yield ratio along chain A stays within the tolerance")
# Chain B: the run that starts at the census season; its last season.
sB <- as.integer(substr(alloc_s[2], 1L, 4L)); aB <- anchor_of(sB)
claim(season_label(aB) == eval_cen, "the second common-factor bad season is anchored in the census season")
eB <- sB; while (any(yl$to_season_start == eB + 1L & yl$common_factor)) eB <- eB + 1L
claim(eB > sB && !(season_label(eB) %in% bad_labels), "chain B continues past the bad season into a season that is not bad")
def("ChainEndB", season_label(eB)); def("ChainYieldRangeB", sprintf("%.3f", chain_range("soja_rendimiento", aB, eB)))
claim(chain_range("soja_rendimiento", aB, eB) < 100 * tol, "the cumulative yield ratio along chain B stays within the tolerance")
# Session 10: the common multiplier of chain B (median cumulative yield ratio across the included departments),
# reported in DATA_SOURCES.md.
chain_ratio <- function(var, from, to) {
  x <- mag[mag$variable == var & mag$id_geo %in% incl & is.finite(mag$valor) & mag$valor > 0, ]
  m <- merge(x[x$season_start == from, c("id_geo", "valor")], x[x$season_start == to, c("id_geo", "valor")], by = "id_geo")
  stopifnot(nrow(m) == length(incl)); stats::median(m$valor.y / m$valor.x)
}
def("ChainYieldRatioB", sprintf("%.3f", chain_ratio("soja_rendimiento", aB, eB)))
# Among bad seasons where the contracts differ, those without an incoming
# transition flagged at the 1 per cent tolerance (their own anchor) are exactly
# the "(1)" seasons. Session 11: the factors are almost, not exactly, common,
# so this does not assert that the other seasons lack departmental variation.
contrib_s <- sea$season_label[abs(sea$advantage_contribution_pp) > 1e-12]
claim(setequal(intersect(contrib_s, season_label(ev_own)), flag1_s), "the only contributing bad season without an incoming transition flagged at 1 per cent carries the (1) mark")
# The publisher's drought transition in training (marca**): just above the
# tolerance, the one transition added at the 2 per cent tolerance.
dr <- tr_yl[tr_yl$dispersion_rel_range >= tols[["One"]] & tr_yl$dispersion_rel_range < tols[["Two"]], ]
claim(nrow(dr) == 1L, "exactly one training transition enters between the 1 and 2 per cent tolerances")
claim(any(grepl("(^|; )marca\\*\\*=", mag$flag[mag$season_label == dr$to_season])), "that transition reaches a season with the publisher's drought mark")
def("DroughtTransFrom", dr$from_season); def("DroughtTransTo", dr$to_season); def("DroughtTransNDept", f0(dr$n_departments))
def("DroughtTransMin", sprintf("%.3f", dr$min_ratio)); def("DroughtTransMax", sprintf("%.3f", dr$max_ratio))
def("DroughtTransRange", f2(100 * dr$dispersion_rel_range))

# ---- figure location -------------------------------------------------------------------
default_results <- normalizePath(file.path(repo_dir, "results"), mustWork = FALSE)
fig_dir <- if (identical(results_dir, default_results)) "../results/figures/" else paste0(file.path(results_dir, "figures"), "/")
if (!file.exists(file.path(results_dir, "figures", "tail_protection_bad_seasons.pdf")) &&
    !file.exists(file.path(results_dir, "figures", "tail_protection_bad_seasons.png"))) stop("Missing figure tail_protection_bad_seasons.{pdf,png}")
if (!file.exists(file.path(results_dir, "figures", "tail_protection_bad_seasons_slides.pdf"))) stop("Missing figure tail_protection_bad_seasons_slides.pdf")
def("FigDir", fig_dir)

# ---- write numbers.tex -------------------------------------------------------------------
hdr <- c("% Generated by paper/make_numbers.R from results/tables/. Do not edit by hand.",
         sprintf("%% Source tables: %s", if (identical(results_dir, default_results)) "results/tables/" else "non-default results directory (test build)"))
body <- sprintf("\\newcommand{\\%s}{%s}", names(macros), unname(macros))
writeLines(c(hdr, body), file.path(paper_dir, "numbers.tex"))

# ---- tables ---------------------------------------------------------------------------------
row_for <- function(U, C, cols) {
  vals <- c(f2(get(U, C, "mean_payout_pct")), f2(get(U, C, "mean_uncovered_loss_pct")), f1(get(U, C, "reduction_E_L2_pct")),
            f2(get(U, C, "rmse_payout_minus_loss_pct")), f1(get(U, C, "tail_uncovered_share_pct")), ftot(get(U, C, "total_payout_no_loss")))
  paste0(labels[[contracts[[C]]]], " & ", paste(vals[cols], collapse = " & "), " \\\\")
}
metric_table <- function(panels, file, cols = 1:6, head_width = "1.75cm", tail_head = "Tail loss uncovered (\\%)") {
  heads <- c("Mean payout", "Mean uncovered loss", "Reduction in mean squared loss (\\%)", "RMSE payout $-$ loss",
             tail_head, "Payout when $L=0$ (total)")
  out <- c(sprintf("\\begin{tabular}{l%s}", strrep("r", length(cols))), "\\toprule",
           paste0("Contract & ", paste(sprintf("\\multicolumn{1}{>{\\raggedleft\\arraybackslash}p{%s}}{%s}", head_width, heads[cols]), collapse = " & "), " \\\\"))
  for (i in seq_along(panels)) {
    U <- panels[[i]]; nm <- names(panels)[i]
    out <- c(out, "\\midrule", if (nzchar(nm)) sprintf("\\multicolumn{%d}{l}{\\textit{%s}} \\\\", length(cols) + 1L, nm))
    out <- c(out, vapply(names(contracts), function(C) row_for(U, C, cols), ""))
  }
  writeLines(c("% Generated by paper/make_numbers.R. Do not edit by hand.", out, "\\bottomrule", "\\end{tabular}"), file.path(tab_out, file))
}
pl <- function(U, what) sprintf("%s: %s department-seasons, %s seasons, mean loss %s", what, f0(get(U, "None", "n_dept_season")), f0(get(U, "None", "n_seasons")), f2(get(U, "None", "mean_loss_pct")))
metric_table(setNames(list("Bad", "All"), c(pl("Bad", "(a) Bad seasons"), pl("All", "(b) All evaluation seasons"))), "metrics_main.tex")
metric_table(setNames(list("BadExcl", "AllExcl"), c(pl("BadExcl", "(a) Bad seasons, excluding 2021/22"), pl("AllExcl", "(b) All evaluation seasons, excluding 2021/22"))), "metrics_sensitivity.tex")
# Slide tables: one panel each, described in the slide note, so no panel row
# wider than the columns.
metric_table(setNames(list("Bad"), ""), "slides_bad.tex", cols = c(1, 2, 5, 6), head_width = "2.2cm", tail_head = "Severe loss unpaid (\\%)")
metric_table(setNames(list("BadExcl"), ""), "slides_sensitivity.tex", cols = c(1, 2, 5), head_width = "2.2cm", tail_head = "Severe loss unpaid (\\%)")

# Season table: area-weighted loss and area-weighted uncovered loss per contract.
uw <- function(s, k) { v <- mbs$weighted_mean_uncovered_loss_pct[mbs$season_start == s & mbs$contract == k]; if (length(v) != 1L) stop("metrics_by_season gap"); f2(v) }
srows <- vapply(seq_len(nrow(sc)), function(i) {
  s <- sc$season_start[i]
  paste(c(sc$season_label[i], f2(sc$weighted_mean_loss_pct[i]), if (sc$is_bad[i]) "yes" else "no",
          vapply(indexed, function(k) uw(s, k), "")), collapse = " & ")
}, "")
writeLines(c("% Generated by paper/make_numbers.R. Do not edit by hand.", "\\begin{tabular}{lrc*{3}{>{\\raggedleft\\arraybackslash}p{1.6cm}}}", "\\toprule",
  "& & & \\multicolumn{3}{c}{Uncovered loss (area-weighted)} \\\\ \\cmidrule(l){4-6}",
  "Season & Loss (area-weighted) & Bad & Rain & NDVI & Combined \\\\", "\\midrule",
  paste0(srows, " \\\\"), "\\bottomrule", "\\end{tabular}"), file.path(tab_out, "seasons.tex"))

# Loss-benchmark sensitivity table (post-hoc).
brow <- function(B) paste(c(bench_labels[[bench[[B]]]], sbget(B, "None", "bad_seasons") |> gsub(pattern = "; ", replacement = ", ", fixed = TRUE),
                           vapply(names(contracts), function(C) f2(sbget(B, C, "mean_uncovered_loss_pct")), "")), collapse = " & ")
wrow <- paste(c("Linear trend, area-weighted", gsub("; ", ", ", sbget("Lin", "None", "bad_seasons"), fixed = TRUE),
                vapply(names(contracts), function(C) f2(sbget("Lin", C, "area_weighted_mean_uncovered_loss_pct")), "")), collapse = " & ")
writeLines(c("% Generated by paper/make_numbers.R. Do not edit by hand.", "\\begin{tabular}{>{\\raggedright\\arraybackslash}p{4.2cm}>{\\raggedright\\arraybackslash}p{3.1cm}rrrr}", "\\toprule",
  "Loss benchmark & Bad seasons & No cover & Rain & NDVI & Combined \\\\", "\\midrule",
  paste0(vapply(names(bench), brow, ""), " \\\\"), "\\midrule", paste0(wrow, " \\\\"), "\\bottomrule", "\\end{tabular}"),
  file.path(tab_out, "benchmarks.tex"))
srow <- function(B) paste(c(c(Lin = "Linear trend", Mean = "Training mean", MeanFive = "Mean, last 5", Median = "Median",
                              TrendExDrought = "Trend excl. drought years")[[B]], f0(sbget(B, "None", "n_bad_seasons")),
                            vapply(names(indexed), function(C) f2(sbget(B, C, "mean_uncovered_loss_pct")), "")), collapse = " & ")
writeLines(c("% Generated by paper/make_numbers.R. Do not edit by hand.", "\\begin{tabular}{lrrrr}", "\\toprule",
  "Loss benchmark & Bad seasons & Rain & NDVI & Combined \\\\", "\\midrule",
  paste0(vapply(names(bench), srow, ""), " \\\\"), "\\bottomrule", "\\end{tabular}"), file.path(tab_out, "slides_benchmarks.tex"))

cat("Wrote", length(macros), "macros to", file.path(paper_dir, "numbers.tex"), "and tables to", tab_out, "\n")
