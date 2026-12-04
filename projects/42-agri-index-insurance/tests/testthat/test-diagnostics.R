# Post-hoc diagnostics (code/R/diagnostics.R) on synthetic data.

test_that("a transition where every department moves by the same factor is flagged", {
  inp <- synthetic_inputs()
  mag <- select_mag(inp$mag)
  # Season 2013 yield = 1.25 x season 2012 yield in every department.
  y12 <- mag$variable == "soja_rendimiento" & mag$season_start == 2012L
  y13 <- mag$variable == "soja_rendimiento" & mag$season_start == 2013L
  mag$valor[y13] <- 1.25 * mag$valor[y12][match(mag$id_geo[y13], mag$id_geo[y12])]
  a <- mag_allocation_diagnostics(mag)
  r <- a[a$variable == "yield_kg_ha" & a$to_season_start == 2013L, ]
  expect_equal(nrow(r), 1L)
  expect_equal(r$n_departments, 3L)
  expect_equal(c(r$min_ratio, r$max_ratio), c(1.25, 1.25), tolerance = 1e-12)
  expect_true(r$common_factor && r$exact_common_factor)
  # The synthetic series otherwise has heterogeneous shocks: no other flag.
  expect_false(any(a$common_factor[!(a$variable == "yield_kg_ha" & a$to_season_start == 2013L) & a$variable == "yield_kg_ha"]))
  expect_equal(unique(a$common_factor_tol), COMMON_FACTOR_TOL)
})

test_that("the advantage decomposition adds up to the headline gap", {
  inp <- synthetic_inputs(geos = c("PY-91", "PY-92", "PY-93", "PY-94"))
  res <- run_analysis(inp, mag_full_rows = 0L)
  skip_if(!any(res$eval_panel_wide$bad_season), "no bad season in the synthetic fixture")
  dg <- run_diagnostics(res, inp)$mag_allocation_advantage
  ms <- res$metrics_summary
  gap <- ms$mean_uncovered_loss_pct[ms$universe == "bad" & ms$contract == "rain_dec_feb"] -
    ms$mean_uncovered_loss_pct[ms$universe == "bad" & ms$contract == "combined_15_15"]
  expect_equal(dg$advantage_contribution_pp[dg$level == "total"], gap, tolerance = 1e-12)
  expect_equal(sum(dg$advantage_contribution_pp[dg$level == "season"]), gap, tolerance = 1e-12)
  expect_equal(sum(dg$advantage_contribution_pp[dg$level == "mark"]), gap, tolerance = 1e-12)
  expect_true(all(dg$mark[dg$level == "season"] %in% c("inbound_common_factor", "flag_1", "rest")))
})

test_that("the linear-trend benchmark reproduces the pre-specified primary estimand", {
  inp <- synthetic_inputs(geos = c("PY-91", "PY-92", "PY-93", "PY-94"))
  res <- run_analysis(inp, mag_full_rows = 0L)
  sb <- run_diagnostics(res, inp)$sensitivity_loss_benchmark
  expect_setequal(unique(sb$benchmark), LOSS_BENCHMARKS)
  lin <- sb[sb$benchmark == "linear_trend", ]
  ms <- res$metrics_summary[res$metrics_summary$universe == "bad", ]
  if (nrow(ms) && ms$n_dept_season[1] > 0) {
    expect_equal(lin$mean_uncovered_loss_pct[match(ms$contract, lin$contract)], ms$mean_uncovered_loss_pct, tolerance = 1e-10)
  }
  expect_equal(lin$n_bad_seasons[1], sum(res$season_classification$is_bad))
})

test_that("a flat benchmark changes losses but never the payouts", {
  ev <- data.frame(geo_id = "A", season_start = 2016:2017, yield_kg_ha = c(100, 200))
  tr <- data.frame(geo_id = "A", season_start = 2007:2015, yield_kg_ha = c(rep(150, 8), 240))
  expect_equal(benchmark_counterfactual(tr, ev, "train_mean", character()), rep(160, 2))
  expect_equal(benchmark_counterfactual(tr, ev, "train_median", character()), rep(150, 2))
  expect_equal(benchmark_counterfactual(tr, ev, "train_mean_last5", character()), rep(168, 2))
  # Excluding 2015 (marked) leaves a flat series at 150.
  expect_equal(benchmark_counterfactual(tr, ev, "linear_trend_excl_drought", "A 2015"), rep(150, 2), tolerance = 1e-9)
})
