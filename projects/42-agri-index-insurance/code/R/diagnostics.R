# Post-hoc diagnostics added in v1.1.0 after an adversarial review. They are
# NOT part of the pre-specified contract and do not change any pre-specified
# result: they describe how the published MAG series is constructed and how
# the primary estimand depends on the loss benchmark. Base R only.
#
# Outputs (written by run_all.R):
#   mag_allocation_diagnostics.csv     year-on-year ratios of the published
#                                      departmental yield and area, by campaign
#                                      transition, with a common-factor flag;
#   mag_allocation_advantage.csv       advantage of the combined contract over
#                                      rainfall on the primary estimand, by bad
#                                      season and by mark;
#   sensitivity_loss_benchmark.csv     primary estimand under alternative loss
#                                      benchmarks, payouts and threshold fixed;
#   sensitivity_loss_benchmark_fixed_seasons.csv
#                                      the same, with the bad seasons held at
#                                      those of the pre-specified benchmark
#                                      (added in v1.1.1, after a second review).

# Declared thresholds. A transition is flagged as a common factor when the
# relative range of the department ratios, max/min - 1, is below
# COMMON_FACTOR_TOL (1%); "exact" when it is below EXACT_FACTOR_TOL (equal up
# to floating-point rounding). The flag describes the published numbers; it
# is consistent with proportional allocation or projection by the publisher
# but does not establish how the numbers were produced.
COMMON_FACTOR_TOL <- 0.01
EXACT_FACTOR_TOL <- 1e-9
# Publisher marks carried in the `flag` column of the MAG input.
MAG_DROUGHT_MARK <- "marca**="   # sheet note: yield loss due to drought
MAG_UNRESOLVED_MARK <- "marca(1)="  # mark without a note in the sheet
MAG_VARIABLE_LABELS <- c(soja_rendimiento = "yield_kg_ha", soja_superficie = "area_ha")

# Ratio of each department's published value in campaign c to its value in
# c-1, for every pair of consecutive campaigns and both variables. All
# departments of the selected workbook with finite, positive values in both
# campaigns enter (not only the departments kept by the support rule).
mag_allocation_diagnostics <- function(mag) {
  out <- list()
  for (v in MAG_VARIABLES) {
    x <- mag[mag$variable == v & is.finite(mag$valor) & mag$valor > 0, c("id_geo", "season_start", "valor")]
    seasons <- sort(unique(x$season_start))
    for (s in seasons[(seasons - 1L) %in% seasons]) {
      m <- merge(x[x$season_start == s - 1L, ], x[x$season_start == s, ], by = "id_geo")
      if (!nrow(m)) next
      r <- m$valor.y / m$valor.x
      disp <- max(r) / min(r) - 1
      out[[length(out) + 1L]] <- data.frame(
        variable = MAG_VARIABLE_LABELS[[v]], from_season = season_label(s - 1L), to_season = season_label(s),
        to_season_start = s, n_departments = nrow(m), min_ratio = min(r), max_ratio = max(r),
        dispersion_rel_range = disp, common_factor = disp < COMMON_FACTOR_TOL,
        exact_common_factor = disp < EXACT_FACTOR_TOL, common_factor_tol = COMMON_FACTOR_TOL,
        stringsAsFactors = FALSE)
    }
  }
  do.call(rbind, out)
}

# Uncovered loss of every contract in the wide evaluation panel.
uncovered <- function(ev, contract) {
  pmax(ev$loss_pct - if (contract == "no_cover") 0 else ev[[paste0("payout_", contract)]], 0)
}

# Share of the combined contract's advantage over rainfall on the primary
# estimand (mean uncovered loss over bad department-seasons) contributed by
# each bad season. Mark of a bad season c: "inbound_common_factor" when the
# inbound yield transition c-1 -> c is flagged as a common factor (a
# description of the published ratios, not a classification of how the
# numbers were produced); otherwise "flag_1" when
# every published yield and area cell of the included departments in c
# carries the publisher mark (1); otherwise "rest".
mag_allocation_advantage <- function(ev, alloc, mag) {
  b <- ev[ev$bad_season, ]
  diff <- uncovered(b, "rain_dec_feb") - uncovered(b, "combined_15_15")
  total <- sum(diff)
  yt <- alloc[alloc$variable == "yield_kg_ha", ]
  rows <- lapply(sort(unique(b$season_start)), function(s) {
    i <- b$season_start == s
    cf <- yt$common_factor[match(s, yt$to_season_start)]
    cells <- mag[mag$season_start == s & mag$id_geo %in% unique(b$geo_id), ]
    f1 <- nrow(cells) > 0 && all(grepl(MAG_UNRESOLVED_MARK, cells$flag, fixed = TRUE))
    data.frame(
      level = "season", season_label = season_label(s), inbound_yield_common_factor = isTRUE(cf),
      all_cells_flag_1 = f1, mark = if (isTRUE(cf)) "inbound_common_factor" else if (f1) "flag_1" else "rest",
      n_dept_season = sum(i), sum_advantage = sum(diff[i]), stringsAsFactors = FALSE)
  })
  s <- do.call(rbind, rows)
  m <- do.call(rbind, lapply(c("inbound_common_factor", "flag_1", "rest"), function(k) data.frame(
    level = "mark", season_label = paste(s$season_label[s$mark == k], collapse = "; "),
    inbound_yield_common_factor = NA, all_cells_flag_1 = NA, mark = k,
    n_dept_season = sum(s$n_dept_season[s$mark == k]), sum_advantage = sum(s$sum_advantage[s$mark == k]),
    stringsAsFactors = FALSE)))
  t <- data.frame(level = "total", season_label = paste(s$season_label, collapse = "; "),
                  inbound_yield_common_factor = NA, all_cells_flag_1 = NA, mark = "all",
                  n_dept_season = nrow(b), sum_advantage = total, stringsAsFactors = FALSE)
  out <- rbind(s, m, t)
  # Contribution to the advantage in percentage points of the sum insured
  # (sums to the headline gap) and as a share of it.
  out$advantage_contribution_pp <- out$sum_advantage / nrow(b)
  out$share_of_advantage_pct <- if (total != 0) 100 * out$sum_advantage / total else NA_real_
  out$sum_advantage <- NULL
  out
}

# Departmental counterfactual yields under alternative benchmarks, each
# estimated on training seasons only.
benchmark_counterfactual <- function(tr, ev, benchmark, drought) {
  cf <- vapply(seq_len(nrow(ev)), function(j) {
    z <- tr[tr$geo_id == ev$geo_id[j], ]
    switch(benchmark,
      linear_trend = { f <- stats::lm(yield_kg_ha ~ season_start, z); sum(stats::coef(f) * c(1, ev$season_start[j])) },
      train_mean = mean(z$yield_kg_ha),
      train_mean_last5 = mean(z$yield_kg_ha[z$season_start > TRAIN_END - 5L]),
      train_median = stats::median(z$yield_kg_ha),
      linear_trend_excl_drought = {
        k <- !paste(z$geo_id, z$season_start) %in% drought
        f <- stats::lm(yield_kg_ha ~ season_start, z[k, ]); sum(stats::coef(f) * c(1, ev$season_start[j]))
      },
      stop("Unknown benchmark ", benchmark))
  }, numeric(1))
  if (any(!is.finite(cf) | cf <= 0)) stop("Non-positive counterfactual yield under ", benchmark)
  cf
}

LOSS_BENCHMARKS <- c("linear_trend", "train_mean", "train_mean_last5", "train_median", "linear_trend_excl_drought")

# Primary estimand under each benchmark. Payouts (triggers and budget scales)
# and the bad-season threshold are those of the pre-specified contract; only
# the counterfactual yield, hence L, the set of bad seasons and U, change.
# "linear_trend_excl_drought" drops the training seasons whose yield cell
# carries the publisher's drought mark (marca**), a source-based criterion.
loss_benchmark_sensitivity <- function(tr, ev, mag) {
  dm <- mag[mag$variable == "soja_rendimiento" & grepl(MAG_DROUGHT_MARK, mag$flag, fixed = TRUE), ]
  drought <- paste(dm$id_geo, dm$season_start)
  do.call(rbind, lapply(LOSS_BENCHMARKS, function(bm) {
    e <- ev
    e$counterfactual_yield_kg_ha <- benchmark_counterfactual(tr, e, bm, drought)
    e$loss_pct <- pmax(0, 100 * (1 - e$yield_kg_ha / e$counterfactual_yield_kg_ha))
    sc <- classify_seasons(e)
    bad <- sc$season_start[sc$is_bad]
    b <- e[e$season_start %in% bad, ]
    excl <- sort(unique(tr$season_start[paste(tr$geo_id, tr$season_start) %in% drought]))
    do.call(rbind, lapply(ALL_CONTRACTS, function(k) {
      u <- uncovered(b, k)
      data.frame(
        benchmark = bm, training_seasons_excluded = if (bm == "linear_trend_excl_drought") paste(season_label(excl), collapse = "; ") else "",
        n_bad_seasons = length(bad), bad_seasons = paste(season_label(bad), collapse = "; "),
        n_dept_season = nrow(b), contract = k,
        mean_loss_pct = if (nrow(b)) mean(b$loss_pct) else NA_real_,
        mean_uncovered_loss_pct = if (nrow(b)) mean(u) else NA_real_,
        area_weighted_mean_uncovered_loss_pct = if (nrow(b)) stats::weighted.mean(u, b$area_ha) else NA_real_,
        stringsAsFactors = FALSE)
    }))
  }))
}

# Primary estimand under each benchmark with the set of bad seasons held at
# the one classified under the pre-specified linear trend (the frozen
# classification of season_classification). Only the counterfactual yield,
# hence L and U, change; payouts and the department-seasons scored do not.
# This separates the change in loss measurement from the reclassification of
# seasons reported in loss_benchmark_sensitivity.
loss_benchmark_sensitivity_fixed_seasons <- function(tr, ev, mag) {
  dm <- mag[mag$variable == "soja_rendimiento" & grepl(MAG_DROUGHT_MARK, mag$flag, fixed = TRUE), ]
  drought <- paste(dm$id_geo, dm$season_start)
  bad <- sort(unique(ev$season_start[ev$bad_season]))
  do.call(rbind, lapply(LOSS_BENCHMARKS, function(bm) {
    e <- ev
    e$counterfactual_yield_kg_ha <- benchmark_counterfactual(tr, e, bm, drought)
    e$loss_pct <- pmax(0, 100 * (1 - e$yield_kg_ha / e$counterfactual_yield_kg_ha))
    b <- e[e$season_start %in% bad, ]
    do.call(rbind, lapply(ALL_CONTRACTS, function(k) {
      u <- uncovered(b, k)
      data.frame(
        benchmark = bm, n_bad_seasons = length(bad), bad_seasons = paste(season_label(bad), collapse = "; "),
        n_dept_season = nrow(b), contract = k, mean_loss_pct = mean(b$loss_pct),
        mean_uncovered_loss_pct = mean(u), stringsAsFactors = FALSE)
    }))
  }))
}

# All diagnostics, from the analysis result and the distributed inputs.
run_diagnostics <- function(res, inputs) {
  mag <- select_mag(inputs$mag)
  alloc <- mag_allocation_diagnostics(mag)
  list(
    mag_allocation_diagnostics = alloc,
    mag_allocation_advantage = mag_allocation_advantage(res$eval_panel_wide, alloc, mag),
    sensitivity_loss_benchmark = loss_benchmark_sensitivity(res$train_panel, res$eval_panel_wide, mag),
    sensitivity_loss_benchmark_fixed_seasons = loss_benchmark_sensitivity_fixed_seasons(res$train_panel, res$eval_panel_wide, mag)
  )
}
