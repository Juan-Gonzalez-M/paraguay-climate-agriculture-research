test_that("calibration sets the training mean payout to the budget of 10", {
  res <- run_analysis(synthetic_inputs(), mag_full_rows = 0L)
  cal <- res$contract_calibration
  expect_equal(cal$contract, CONTRACTS)
  expect_equal(cal$target_mean_payout, rep(10, 3), tolerance = 1e-12)
  expect_equal(cal$budget_scale, 10 / cal$mean_gross_payout_train, tolerance = 1e-12)
})

test_that("triggers fire at the pooled training quantile (type 7) of the z-scores", {
  tr <- data.frame(rain_mm_dec_feb_z = c(-2, -1, 0, 1, 2, 3), ndvi_nov_jan_z = c(3, 2, 1, 0, -1, -2))
  q <- trigger_thresholds(tr)
  expect_equal(q[["rain"]], as.numeric(stats::quantile(tr$rain_mm_dec_feb_z, 1 / 3, type = 7)))
  expect_equal(q[["rain"]], -2 + (5 / 3) * 1)  # (n-1)p = 5/3 between sorted values 2 and 3
  expect_equal(gross_payout(tr, "rain_dec_feb", q), 30 * (tr$rain_mm_dec_feb_z <= q[["rain"]]))
  expect_equal(gross_payout(tr, "ndvi_nov_jan", q), 30 * (tr$ndvi_nov_jan_z <= q[["ndvi"]]))
  expect_equal(gross_payout(tr, "combined_15_15", q),
               15 * (tr$rain_mm_dec_feb_z <= q[["rain"]]) + 15 * (tr$ndvi_nov_jan_z <= q[["ndvi"]]))
  # A value exactly at the threshold triggers (<=).
  at <- data.frame(rain_mm_dec_feb_z = q[["rain"]], ndvi_nov_jan_z = 99)
  expect_equal(gross_payout(at, "rain_dec_feb", q), 30)
})

test_that("hypothetical loss is truncated at zero", {
  trend <- data.frame(geo_id = "A", intercept = 0, annual_slope = 1)
  ev <- data.frame(geo_id = c("A", "A"), season_start = c(2000L, 2000L), yield_kg_ha = c(2500, 1500))
  out <- add_losses(ev, trend)
  expect_equal(out$counterfactual_yield_kg_ha, c(2000, 2000))
  expect_equal(out$loss_pct, c(0, 25))
})

test_that("support rule keeps only departments with nine valid training seasons", {
  inp <- synthetic_inputs()
  # Drop one training season of PY-93 (yield missing => not in the panel).
  inp$mag <- inp$mag[!(inp$mag$id_geo == "PY-93" & inp$mag$fecha == "2010-07-01" & inp$mag$variable == "soja_rendimiento"), ]
  res <- run_analysis(inp, mag_full_rows = 0L)
  sup <- res$department_support
  expect_equal(sup$geo_id, c("PY-91", "PY-92", "PY-93"))
  expect_equal(sup$n_valid_train, c(9L, 9L, 8L))
  expect_equal(sup$included, c(TRUE, TRUE, FALSE))
  expect_equal(sup$reason, c("nine_training_seasons", "nine_training_seasons", "incomplete_training_history"))
  expect_false("PY-93" %in% res$evaluation_panel$geo_id)
  expect_equal(res$n_train, 18L)
})

test_that("climate windows require all three months and finite values", {
  x <- synthetic_long(c("2010-12-01", "2011-01-01", "2011-02-01",   # season 2010 complete
                        "2011-12-01", "2012-01-01",                  # season 2011 lacks February
                        "2012-12-01", "2013-01-01", "2013-02-01"),   # season 2012 has a non-finite month
                      "A", "precipitacion", c(1, 2, 3, 10, 20, 100, NaN, 300))
  r <- rain_dec_feb(x)
  r <- r[order(r$season_start), ]
  expect_equal(r$rain_mm_dec_feb[r$season_start == 2010], 6)
  expect_true(is.na(r$rain_mm_dec_feb[r$season_start == 2011]))
  # A non-finite month makes the window incomplete: the season is absent or NA.
  expect_true(!(2012 %in% r$season_start) || is.na(r$rain_mm_dec_feb[r$season_start == 2012]))
})

test_that("windows cross the calendar year: Dec c with Jan-Feb c+1; Nov-Dec c with Jan c+1", {
  x <- synthetic_long(c("2015-11-01", "2015-12-01", "2016-01-01", "2016-02-01", "2016-03-01"),
                      "A", "precipitacion", c(1000, 1, 2, 4, 1000))
  r <- rain_dec_feb(x)
  expect_equal(r$season_start, 2015L)
  expect_equal(r$rain_mm_dec_feb, 7)
  y <- synthetic_long(c("2015-10-01", "2015-11-01", "2015-12-01", "2016-01-01", "2016-02-01"),
                      "A", "modis_ndvi", c(9, 0.3, 0.6, 0.9, 9))
  n <- ndvi_nov_jan(y)
  expect_equal(n$season_start, 2015L)
  expect_equal(n$ndvi_nov_jan, 0.6)
})

test_that("sensitivity drops 2021/22 without recalibrating", {
  res <- run_analysis(synthetic_inputs(), mag_full_rows = 0L)
  sens <- res$sensitivity_excl_2021_22
  expect_equal(unique(sens$universe), c("all_excl_2021_22", "bad_excl_2021_22"))
  all_rows <- sens[sens$universe == "all_excl_2021_22", ]
  expect_equal(unique(all_rows$n_seasons), 8L)
  # Recompute from the evaluation panel with the SAME payouts (no recalibration).
  p <- res$evaluation_panel
  p <- p[p$season_start != 2021L & p$contract == "rain_dec_feb", ]
  expect_equal(all_rows$mean_payout_pct[all_rows$contract == "rain_dec_feb"], mean(p$payout_pct))
  expect_equal(all_rows$mean_uncovered_loss_pct[all_rows$contract == "rain_dec_feb"], mean(p$uncovered_loss_pct))
  expect_equal(nrow(sens), 8L)
})

test_that("bad seasons use the area-weighted mean loss threshold of 10%", {
  res <- run_analysis(synthetic_inputs(), mag_full_rows = 0L)
  p <- res$evaluation_panel[res$evaluation_panel$contract == "no_cover", ]
  w <- sapply(split(p, p$season_start), function(z) stats::weighted.mean(z$loss_pct, z$area_ha))
  expect_equal(res$season_classification$is_bad, unname(w >= 10))
  expect_equal(res$season_classification$season_label[1], "2016/17")
})

test_that("the MAG selection keeps only the pre-specified workbook", {
  inp <- synthetic_inputs()
  other <- inp$mag[1, ]
  other$archivo_origen <- paste0(MAG_EXCLUDED_BOOK, "R1C1")
  other$fecha <- "2030-07-01"
  inp$mag <- rbind(inp$mag, other)
  expect_equal(nrow(select_mag(inp$mag)), nrow(inp$mag) - 1L)
  dup <- rbind(inp$mag, inp$mag[1, ])
  expect_error(select_mag(dup), "Duplicated key")
})

test_that("MAG provenance uses public workbook, sheet and cell identifiers", {
  sel <- mag_source_selection(select_mag(synthetic_inputs()$mag))
  expect_false(any(grepl("/", c(sel$selected_source, sel$excluded_source), fixed = TRUE)))
  expect_equal(sel$selected_source, "1 - SERIEHISTORICA_16_principales.xlsx#SOJA!")
  # A local folder before the workbook name still matches; a different
  # workbook whose name ends the same way does not.
  expect_equal(is_mag_book(c(paste0("mag/some_folder/", MAG_BOOK, "R49C2"), paste0(MAG_BOOK, "R1C1"),
                             paste0("mag/x/1", MAG_BOOK, "R1C1"), paste0("mag/y/", MAG_EXCLUDED_BOOK, "R1C1"))),
               c(TRUE, TRUE, FALSE, FALSE))
})

# --- Guards on window completeness (synthetic fixtures) ---------------------

test_that("a duplicated month cannot stand in for a missing one", {
  # Season 2010: December, January and January again; February is missing.
  # Three rows, but only two distinct months.
  x <- synthetic_long(c("2010-12-01", "2011-01-01", "2011-01-01"), "A", "precipitacion", c(1, 2, 2))
  expect_error(rain_dec_feb(x), "Duplicated month")
  y <- synthetic_long(c("2010-11-01", "2010-11-01", "2011-01-01"), "A", "modis_ndvi", c(0.5, 0.5, 0.6))
  expect_error(ndvi_nov_jan(y), "Duplicated month")
  # The same fixture inside a full run stops the analysis.
  inp <- synthetic_inputs()
  i <- which(inp$chirps$id_geo == "PY-92" & inp$chirps$fecha == "2012-02-01")
  inp$chirps$fecha[i] <- "2012-01-01"
  expect_error(run_analysis(inp, mag_full_rows = 0L), "Duplicated month")
})

test_that("an NA climate window stops the run at the support rule (training or evaluation)", {
  for (date in c("2011-01-01", "2020-01-01")) {   # training season 2010; evaluation season 2019
    inp <- synthetic_inputs()
    inp$chirps$valor[inp$chirps$id_geo == "PY-91" & inp$chirps$fecha == date] <- NA_real_
    expect_error(run_analysis(inp, mag_full_rows = 0L), "Non-finite yield, area or climate window")
  }
  inp <- synthetic_inputs()
  inp$modis$valor[inp$modis$id_geo == "PY-93" & inp$modis$fecha == "2009-11-01"] <- NA_real_
  expect_error(run_analysis(inp, mag_full_rows = 0L), "Non-finite yield, area or climate window")
})

# The independent Python verifier carries the same guards. It is run on a
# synthetic repository root; the guards fire before any result table is read.
run_verifier_on <- function(inp) {
  py <- Sys.which("python3")
  skip_if(!nzchar(py), "python3 not available")
  root <- normalizePath(file.path(testthat::test_path(), "..", ".."))
  tmp <- tempfile("paii_verifier_")
  dir.create(file.path(tmp, "data", "derived"), recursive = TRUE)
  dir.create(file.path(tmp, "results", "tables"), recursive = TRUE)
  on.exit(unlink(tmp, recursive = TRUE), add = TRUE)
  for (nm in names(DERIVED_FILES)) utils::write.csv(inp[[nm]], file.path(tmp, DERIVED_FILES[[nm]]), row.names = FALSE)
  sha <- sha256_file(file.path(tmp, DERIVED_FILES))
  utils::write.csv(data.frame(input = names(DERIVED_FILES), file = unname(DERIVED_FILES), sha256 = sha, source_rows = 0L),
                   file.path(tmp, "data", "MANIFEST.csv"), row.names = FALSE)
  utils::write.csv(data.frame(role = names(DERIVED_FILES), file = unname(DERIVED_FILES), sha256 = sha),
                   file.path(tmp, "results", "tables", "input_manifest.csv"), row.names = FALSE)
  utils::write.csv(validate_calendar(inp$calendar), file.path(tmp, "results", "tables", "calendar_validation.csv"),
                   row.names = FALSE)
  out <- suppressWarnings(system2(py, c("-I", shQuote(file.path(root, "code", "verify_independent.py")),
                                        "--root", shQuote(tmp)), stdout = TRUE, stderr = TRUE))
  list(status = attr(out, "status"), output = paste(out, collapse = "\n"))
}

test_that("the Python verifier fails loudly on a duplicated month", {
  inp <- synthetic_inputs()
  i <- which(inp$chirps$id_geo == "PY-92" & inp$chirps$fecha == "2012-02-01")
  inp$chirps$fecha[i] <- "2012-01-01"
  res <- run_verifier_on(inp)
  expect_false(is.null(res$status) || res$status == 0)
  expect_match(res$output, "duplicated month")
})

test_that("the Python verifier fails loudly on an NA climate window", {
  inp <- synthetic_inputs()
  inp$chirps$valor[inp$chirps$id_geo == "PY-91" & inp$chirps$fecha == "2020-01-01"] <- NA_real_
  res <- run_verifier_on(inp)
  expect_false(is.null(res$status) || res$status == 0)
  expect_match(res$output, "incomplete or non-finite climate window")
})

# --- Coverage guard before the climate join (v1.1.0) -------------------------

test_that("an entirely absent climate window stops the run instead of shrinking the panel", {
  inp <- synthetic_inputs()
  drop <- inp$chirps$id_geo == "PY-92" & inp$chirps$fecha %in% c("2019-12-01", "2020-01-01", "2020-02-01")
  inp$chirps <- inp$chirps[!drop, ]   # evaluation season 2019 of PY-92 has no rainfall rows at all
  expect_error(run_analysis(inp, mag_full_rows = 0L), "Climate window absent")
  inp <- synthetic_inputs()
  drop <- inp$modis$id_geo == "PY-91" & inp$modis$fecha %in% c("2008-11-01", "2008-12-01", "2009-01-01")
  inp$modis <- inp$modis[!drop, ]     # training season 2008 of PY-91 has no NDVI rows at all
  expect_error(run_analysis(inp, mag_full_rows = 0L), "Climate window absent")
})

test_that("the Python verifier fails loudly on an entirely absent climate window", {
  inp <- synthetic_inputs()
  drop <- inp$chirps$id_geo == "PY-92" & inp$chirps$fecha %in% c("2019-12-01", "2020-01-01", "2020-02-01")
  inp$chirps <- inp$chirps[!drop, ]
  res <- run_verifier_on(inp)
  expect_false(is.null(res$status) || res$status == 0)
  expect_match(res$output, "climate window absent")
})

test_that("the calendar status says the Dec-Feb window overlaps, but is not contained in, the harvest", {
  v <- validate_calendar(synthetic_inputs()$calendar)
  expect_equal(v$status, c("month_overlap_with_harvest_dec_mar_not_contained", "early_signal_nov_jan_not_certified_stage"))
})
