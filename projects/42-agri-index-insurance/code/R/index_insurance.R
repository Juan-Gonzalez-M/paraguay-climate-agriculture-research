# Pre-specified comparison of hypothetical index-insurance contracts for
# departmental soybean in Paraguay. Pure functions, base R only.
#
# This is a faithful translation of the reference implementation: same
# filters, same order of operations, same quantile type (7), no randomness.
# See docs/methodology.md for the pre-specified contract.

# ---------------------------------------------------------------------------
# Constants fixed by the pre-specified contract
# ---------------------------------------------------------------------------
# MAG workbooks are identified by their public file name, sheet and (in the
# provenance column) cell, "<workbook>#<sheet>!R<row>C<col>". Provenance
# strings in data/derived may carry a local folder before the workbook name;
# is_mag_book() matches the workbook name at the start or after a "/".
MAG_BOOK <- "1 - SERIEHISTORICA_16_principales.xlsx#SOJA!"
MAG_EXCLUDED_BOOK <- "SERIE_HISTORICA_CULTIVOSTEMPORALES.xlsx#SOJA!"
is_mag_book <- function(x, book = MAG_BOOK) startsWith(x, book) | grepl(paste0("/", book), x, fixed = TRUE)
MAG_VARIABLES <- c("soja_rendimiento", "soja_superficie")

TRAIN_START <- 2007L
TRAIN_END <- 2015L
EVAL_START <- 2016L
EVAL_END <- 2024L
N_TRAIN_SEASONS <- 9L        # support rule: all nine training seasons valid
TRIGGER_QUANTILE <- 1 / 3
TARGET_BUDGET <- 10          # mean payout per department-season in training
BAD_SEASON_LOSS <- 10        # area-weighted mean loss (%) defining a bad season
TAIL_LOSS <- 20              # individual loss (%) defining the tail

CONTRACTS <- c("rain_dec_feb", "ndvi_nov_jan", "combined_15_15")
ALL_CONTRACTS <- c("no_cover", CONTRACTS)
INDEX_VARIABLES <- c("rain_mm_dec_feb", "ndvi_nov_jan")

# Row order of metrics_by_season.csv. The reference implementation split the
# long panel by (contract, season) with contracts as an alphabetically sorted
# factor of their original labels; this explicit order reproduces that row
# order exactly.
SEASON_TABLE_CONTRACT_ORDER <- c("combined_15_15", "rain_dec_feb", "ndvi_nov_jan", "no_cover")

season_label <- function(season_start) paste0(season_start, "/", substr(season_start + 1L, 3L, 4L))

# ---------------------------------------------------------------------------
# Crop calendar: the run stops unless the published soybean (zafra) harvest
# months span December to February; Nov-Jan NDVI is an early signal, not a
# certified crop stage. The check is at whole-month resolution and ignores
# parte_inicio ("fines", late December): the Dec-Feb window overlaps the
# harvest months but is not contained in the harvest window, because the
# first weeks of December precede the harvest start. Since v1.1.0 the status
# label says so (it read "contained_in_published_harvest_dec_mar" before;
# code/check_parity.R maps it to the reference label). The window was not
# chosen on phenological grounds.
# ---------------------------------------------------------------------------
validate_calendar <- function(calendar) {
  soy <- calendar[calendar$cultivo == "soja" & calendar$temporada == "zafra", ]
  if (!nrow(soy)) stop("Calendar has no soybean zafra rows")
  harvest <- soy[soy$etapa == "cosecha", ]
  if (!any(harvest$mes_inicio <= 12 & harvest$mes_fin >= 2)) stop("Calendar does not support the Dec-Feb window")
  data.frame(
    window = c("rain_dec_feb", "ndvi_nov_jan"),
    status = c("month_overlap_with_harvest_dec_mar_not_contained", "early_signal_nov_jan_not_certified_stage"),
    source = c(harvest$documento[[1]], soy$documento[[1]]),
    stringsAsFactors = FALSE
  )
}

# ---------------------------------------------------------------------------
# MAG: source workbook selected before estimation. Duplicate or version
# disposition is never inferred from equal values; only the historical
# 16-crop workbook, sheet SOJA, is used.
# ---------------------------------------------------------------------------
select_mag <- function(mag0) {
  mag <- mag0[mag0$nivel_geo == "departamento" & mag0$variable %in% MAG_VARIABLES &
                is_mag_book(mag0$archivo_origen), ]
  if (!nrow(mag)) stop("The selected MAG source produced no rows")
  mag$season_start <- as.integer(substr(mag$fecha, 1L, 4L))
  key <- paste(mag$id_geo, mag$season_start, mag$variable, sep = "|")
  if (anyDuplicated(key)) stop("Duplicated key inside the selected MAG workbook")
  mag
}

mag_source_selection <- function(mag) {
  data.frame(
    selected_source = MAG_BOOK, selected_rows = nrow(mag), excluded_source = MAG_EXCLUDED_BOOK,
    reason = "Duplicate or version disposition is not inferred from equal values; pre-specified historical workbook",
    stringsAsFactors = FALSE
  )
}

# ---------------------------------------------------------------------------
# Complete climate windows: season c uses months `months_c` of year c and
# `months_c1` of year c+1. All months must be present and finite.
# ---------------------------------------------------------------------------
climate_window <- function(raw, variable, months_c, months_c1, fun, label) {
  x <- raw[raw$nivel_geo == "departamento" & raw$variable == variable, c("fecha", "id_geo", "valor")]
  names(x) <- c("date", "geo_id", "value")
  x$y <- as.integer(substr(x$date, 1L, 4L))
  x$m <- as.integer(substr(x$date, 6L, 7L))
  x$season_start <- ifelse(x$m %in% months_c, x$y, ifelse(x$m %in% months_c1, x$y - 1L, NA_integer_))
  x <- x[!is.na(x$season_start), ]
  # Guard (no effect on the distributed inputs): a window must hold three
  # DISTINCT months. Without it, a duplicated month could stand in for a
  # missing one, because the completeness test below counts rows.
  ym <- paste(x$geo_id, x$y, x$m)
  if (anyDuplicated(ym)) stop("Duplicated month in the ", label, " window input (geo year month): ",
                              ym[anyDuplicated(ym)], call. = FALSE)
  need <- length(months_c) + length(months_c1)
  a <- stats::aggregate(value ~ geo_id + season_start, x,
                        function(v) if (length(v) == need && all(is.finite(v))) fun(v) else NA_real_)
  names(a)[3] <- label
  a
}

rain_dec_feb <- function(chirps) climate_window(chirps, "precipitacion", 12L, c(1L, 2L), sum, "rain_mm_dec_feb")
ndvi_nov_jan <- function(modis) climate_window(modis, "modis_ndvi", c(11L, 12L), 1L, mean, "ndvi_nov_jan")

# ---------------------------------------------------------------------------
# Panel: MAG yield and area joined to both climate windows; positive area and
# yield; training 2007-2015 and evaluation 2016-2024 (initial year of season).
# ---------------------------------------------------------------------------
build_panel <- function(mag, rain, ndvi) {
  yield <- mag[mag$variable == "soja_rendimiento", c("id_geo", "season_start", "valor")]
  names(yield) <- c("geo_id", "season_start", "yield_kg_ha")
  area <- mag[mag$variable == "soja_superficie", c("id_geo", "season_start", "valor")]
  names(area) <- c("geo_id", "season_start", "area_ha")
  d <- merge(yield, area, by = c("geo_id", "season_start"), all = TRUE)
  # Coverage guard (no effect on the distributed inputs): every contract-period
  # department-season with finite, positive yield and area must have both
  # climate windows, so that the inner join below cannot shrink the panel
  # silently. A window that exists but is incomplete is NA and is stopped by
  # support_rule().
  ok <- is.finite(d$area_ha) & d$area_ha > 0 & is.finite(d$yield_kg_ha) & d$yield_kg_ha > 0 &
    d$season_start >= TRAIN_START & d$season_start <= EVAL_END
  k <- paste(d$geo_id, d$season_start)[ok]
  miss <- k[!(k %in% paste(rain$geo_id, rain$season_start) & k %in% paste(ndvi$geo_id, ndvi$season_start))]
  if (length(miss)) stop("Climate window absent for contract-period department-season(s) with valid yield and area: ",
                         paste(utils::head(miss, 5), collapse = ", "), call. = FALSE)
  d <- Reduce(function(x, y) merge(x, y, by = c("geo_id", "season_start"), all = FALSE), list(d, rain, ndvi))
  d <- d[order(d$geo_id, d$season_start), ]
  d <- d[is.finite(d$area_ha) & d$area_ha > 0 & is.finite(d$yield_kg_ha) & d$yield_kg_ha > 0, ]
  d$season_label <- season_label(d$season_start)
  d$sample <- ifelse(d$season_start >= TRAIN_START & d$season_start <= TRAIN_END, "train",
                     ifelse(d$season_start >= EVAL_START & d$season_start <= EVAL_END, "eval", "outside_contract"))
  d <- d[d$sample != "outside_contract", ]
  if (!all(c("train", "eval") %in% d$sample)) stop("The panel lacks one of the contract samples")
  d
}

# Support rule fixed in the contract: nine complete training seasons.
support_rule <- function(d) {
  # Guard (no effect on the distributed inputs): every panel row counted by
  # the support rule must carry finite yield, area and climate windows. An
  # incomplete window is NA after climate_window(); it must stop the run, not
  # count as a valid season.
  vals <- d[, c("yield_kg_ha", "area_ha", INDEX_VARIABLES)]
  bad <- !Reduce(`&`, lapply(vals, is.finite))
  if (any(bad)) stop("Non-finite yield, area or climate window in the panel entering the support rule: ",
                     paste(utils::head(paste(d$geo_id[bad], d$season_start[bad]), 5), collapse = ", "),
                     call. = FALSE)
  n_train <- table(d$geo_id[d$sample == "train"])
  supported <- names(n_train)[n_train == N_TRAIN_SEASONS]
  ids <- sort(unique(d$geo_id))
  support <- data.frame(
    geo_id = ids, n_valid_train = as.integer(n_train[ids]), included = ids %in% supported,
    reason = ifelse(ids %in% supported, "nine_training_seasons", "incomplete_training_history"),
    stringsAsFactors = FALSE
  )
  support$n_valid_train[is.na(support$n_valid_train)] <- 0L
  support
}

# Standardization by department using training seasons only.
standardize <- function(d) {
  norm_rows <- list()
  is_train <- d$sample == "train"
  for (v in INDEX_VARIABLES) {
    mu <- tapply(d[is_train, v], d$geo_id[is_train], mean)
    sdv <- tapply(d[is_train, v], d$geo_id[is_train], stats::sd)
    if (any(!is.finite(sdv) | sdv == 0)) stop("Zero or non-finite training SD for ", v)
    d[[paste0(v, "_z")]] <- (d[[v]] - unname(mu[d$geo_id])) / unname(sdv[d$geo_id])
    norm_rows[[v]] <- data.frame(variable = v, geo_id = names(mu), train_mean = as.numeric(mu),
                                 train_sd = as.numeric(sdv), stringsAsFactors = FALSE)
  }
  list(panel = d, normalization = do.call(rbind, norm_rows))
}

# Pooled training quantile (type 7) of each standardized index.
trigger_thresholds <- function(tr) {
  c(rain = as.numeric(stats::quantile(tr$rain_mm_dec_feb_z, probs = TRIGGER_QUANTILE, names = FALSE, type = 7)),
    ndvi = as.numeric(stats::quantile(tr$ndvi_nov_jan_z, probs = TRIGGER_QUANTILE, names = FALSE, type = 7)))
}

contract_parameters <- function(q) {
  data.frame(
    parameter = c("train_start", "train_end", "eval_start", "eval_end", "trigger_quantile",
                  "rain_threshold_z", "ndvi_threshold_z", "target_mean_budget"),
    value = c(TRAIN_START, TRAIN_END, EVAL_START, EVAL_END, TRIGGER_QUANTILE, q[["rain"]], q[["ndvi"]], TARGET_BUDGET),
    stringsAsFactors = FALSE
  )
}

# ---------------------------------------------------------------------------
# Hypothetical loss: departmental linear yield trend fitted on training only;
# loss = max(0, 100 * (1 - y / y*)).
# ---------------------------------------------------------------------------
fit_trends <- function(tr) {
  do.call(rbind, lapply(split(tr, tr$geo_id), function(z) {
    if (nrow(z) < 3L) stop("Fewer than three training seasons: ", z$geo_id[[1]])
    fit <- stats::lm(yield_kg_ha ~ season_start, data = z)
    data.frame(geo_id = z$geo_id[[1]], intercept = unname(stats::coef(fit)[1]),
               annual_slope = unname(stats::coef(fit)[2]), n_train = nrow(z), stringsAsFactors = FALSE)
  }))
}

add_losses <- function(ev, trend) {
  i <- match(ev$geo_id, trend$geo_id)
  ev$counterfactual_yield_kg_ha <- unname(trend$intercept[i]) + unname(trend$annual_slope[i]) * ev$season_start
  if (any(!is.finite(ev$counterfactual_yield_kg_ha) | ev$counterfactual_yield_kg_ha <= 0)) stop("Non-positive counterfactual yield")
  ev$loss_pct <- pmax(0, 100 * (1 - ev$yield_kg_ha / ev$counterfactual_yield_kg_ha))
  ev
}

# ---------------------------------------------------------------------------
# Contracts: binary triggers at the training thresholds; gross payout 30, 30
# or 15 + 15; one training constant scales the mean payout to TARGET_BUDGET.
# ---------------------------------------------------------------------------
gross_payout <- function(x, contract, q) {
  if (contract == "rain_dec_feb") 30 * as.numeric(x$rain_mm_dec_feb_z <= q[["rain"]])
  else if (contract == "ndvi_nov_jan") 30 * as.numeric(x$ndvi_nov_jan_z <= q[["ndvi"]])
  else 15 * as.numeric(x$rain_mm_dec_feb_z <= q[["rain"]]) + 15 * as.numeric(x$ndvi_nov_jan_z <= q[["ndvi"]])
}

calibrate <- function(tr, q) {
  do.call(rbind, lapply(CONTRACTS, function(k) {
    b <- gross_payout(tr, k, q)
    scale <- TARGET_BUDGET / mean(b)
    if (!is.finite(scale)) stop("Contract without training triggers: ", k)
    data.frame(contract = k, mean_gross_payout_train = mean(b), budget_scale = scale,
               target_mean_payout = mean(b * scale), max_normalized_payout = max(b * scale),
               stringsAsFactors = FALSE)
  }))
}

add_payouts <- function(ev, cal, q) {
  for (k in CONTRACTS) ev[[paste0("payout_", k)]] <- gross_payout(ev, k, q) * cal$budget_scale[match(k, cal$contract)]
  ev
}

# Frozen bad-season classification: area-weighted mean loss >= 10%.
classify_seasons <- function(ev) {
  do.call(rbind, lapply(split(ev, ev$season_start), function(z) data.frame(
    season_start = z$season_start[[1]], season_label = z$season_label[[1]], n_departments = nrow(z),
    weighted_mean_loss_pct = stats::weighted.mean(z$loss_pct, z$area_ha),
    is_bad = stats::weighted.mean(z$loss_pct, z$area_ha) >= BAD_SEASON_LOSS,
    stringsAsFactors = FALSE
  )))
}

# ---------------------------------------------------------------------------
# Metrics
# ---------------------------------------------------------------------------
metrics_row <- function(z, contract, universe) {
  payout <- if (contract == "no_cover") rep(0, nrow(z)) else z[[paste0("payout_", contract)]]
  L <- z$loss_pct
  U <- pmax(L - payout, 0)
  tail <- L >= TAIL_LOSS
  data.frame(
    universe = universe, contract = contract, n_dept_season = nrow(z), n_seasons = length(unique(z$season_start)),
    mean_loss_pct = mean(L), mean_payout_pct = mean(payout), mean_uncovered_loss_pct = mean(U),
    reduction_E_L2_pct = 100 * (1 - mean(U^2) / mean(L^2)), rmse_payout_minus_loss_pct = sqrt(mean((payout - L)^2)),
    mean_payout_no_loss_pct = if (any(L == 0)) mean(payout[L == 0]) else NA_real_,
    total_payout_no_loss = sum(payout[L == 0]), tail_loss_total = sum(L[tail]), tail_uncovered_loss_total = sum(U[tail]),
    tail_uncovered_share_pct = if (any(tail)) 100 * sum(U[tail]) / sum(L[tail]) else NA_real_,
    stringsAsFactors = FALSE
  )
}

metrics <- function(ev, universe_all, universe_bad) {
  rbind(do.call(rbind, lapply(ALL_CONTRACTS, metrics_row, z = ev, universe = universe_all)),
        do.call(rbind, lapply(ALL_CONTRACTS, metrics_row, z = ev[ev$bad_season, ], universe = universe_bad)))
}

evaluation_panel <- function(ev) {
  cols <- c("geo_id", "season_start", "season_label", "area_ha", "yield_kg_ha",
            "counterfactual_yield_kg_ha", "loss_pct", "bad_season")
  long <- do.call(rbind, lapply(ALL_CONTRACTS, function(k) data.frame(
    ev[, cols], contract = k, payout_pct = if (k == "no_cover") 0 else ev[[paste0("payout_", k)]],
    stringsAsFactors = FALSE)))
  long$uncovered_loss_pct <- pmax(long$loss_pct - long$payout_pct, 0)
  long
}

metrics_by_season <- function(long) {
  f <- factor(long$contract, levels = SEASON_TABLE_CONTRACT_ORDER)
  do.call(rbind, lapply(split(long, list(f, long$season_start), drop = TRUE), function(z) data.frame(
    contract = z$contract[[1]], season_start = z$season_start[[1]], season_label = z$season_label[[1]],
    bad_season = z$bad_season[[1]], n = nrow(z),
    weighted_mean_loss_pct = stats::weighted.mean(z$loss_pct, z$area_ha),
    weighted_mean_payout_pct = stats::weighted.mean(z$payout_pct, z$area_ha),
    weighted_mean_uncovered_loss_pct = stats::weighted.mean(z$uncovered_loss_pct, z$area_ha),
    stringsAsFactors = FALSE
  )))
}

# ---------------------------------------------------------------------------
# Full analysis. `inputs` is a list with data frames mag, chirps, modis and
# calendar (long format as distributed in data/derived). `mag_full_rows` is the
# row count of the full MAG source file, a documented manifest constant.
# ---------------------------------------------------------------------------
run_analysis <- function(inputs, mag_full_rows) {
  calendar_validation <- validate_calendar(inputs$calendar)

  mag <- select_mag(inputs$mag)
  duplicates_collapsed <- 0L
  selection <- mag_source_selection(mag)

  rain <- rain_dec_feb(inputs$chirps)
  ndvi <- ndvi_nov_jan(inputs$modis)
  d <- build_panel(mag, rain, ndvi)

  support <- support_rule(d)
  d <- d[d$geo_id %in% support$geo_id[support$included], ]

  s <- standardize(d)
  d <- s$panel
  tr <- d[d$sample == "train", ]
  ev <- d[d$sample == "eval", ]
  q <- trigger_thresholds(tr)
  params <- contract_parameters(q)

  trend <- fit_trends(tr)
  ev <- add_losses(ev, trend)

  cal <- calibrate(tr, q)
  ev <- add_payouts(ev, cal, q)

  seasons <- classify_seasons(ev)
  ev$bad_season <- seasons$is_bad[match(ev$season_start, seasons$season_start)]

  summary <- metrics(ev, "all", "bad")
  long <- evaluation_panel(ev)
  by_season <- metrics_by_season(long)

  # Single announced sensitivity: drop 2021/22 from evaluation, no recalibration.
  sens <- ev[ev$season_start != 2021L, ]
  sensitivity <- metrics(sens, "all_excl_2021_22", "bad_excl_2021_22")

  row_accounting <- data.frame(
    step = c("mag_rows_full_source", "mag_soy_department_selected_book", "mag_duplicates_collapsed",
             "panel_with_climate", "train", "eval", "bad_seasons"),
    n = c(mag_full_rows, nrow(mag), duplicates_collapsed, nrow(d), nrow(tr), nrow(ev), sum(seasons$is_bad)),
    stringsAsFactors = FALSE
  )

  list(
    calendar_validation = calendar_validation, mag_source_selection = selection,
    department_support = support, index_normalization = s$normalization,
    contract_parameters = params, yield_trends = trend, contract_calibration = cal,
    season_classification = seasons, metrics_summary = summary, evaluation_panel = long,
    metrics_by_season = by_season, sensitivity_excl_2021_22 = sensitivity, row_accounting = row_accounting,
    n_train = nrow(tr), n_eval = nrow(ev),
    # Wide panels used by the post-hoc diagnostics (code/R/diagnostics.R);
    # not written to results/ as such.
    train_panel = tr, eval_panel_wide = ev
  )
}

# Primary comparison figure: mean uncovered loss in bad evaluation seasons.
# Style of the public notes (paper/style/pub.mplstyle), replicated in base
# graphics: serif text, Okabe-Ito colours, no title inside the plot (the
# caption carries it), light horizontal grid, no top or right axis. The pdf()
# device can only reference the base-14 fonts, so the serif face is Times,
# not the Computer Modern of the matplotlib style. Drawn at printed size.
FIG_COLOURS <- c(no_cover = "#999999", rain_dec_feb = "#0072B2", ndvi_nov_jan = "#009E73", combined_15_15 = "#D55E00")
FIG_LABELS <- c(no_cover = "No cover", rain_dec_feb = "Rain", ndvi_nov_jan = "NDVI", combined_15_15 = "Combined")
plot_tail_protection <- function(summary, family = "serif", ylab = TRUE) {
  prim <- summary[summary$universe == "bad", ]
  prim <- prim[match(names(FIG_LABELS), prim$contract), ]
  if (anyNA(prim$contract)) stop("plot_tail_protection: missing contract in metrics_summary")
  y <- prim$mean_uncovered_loss_pct
  top <- max(pretty(c(0, 1.12 * max(y))))
  graphics::par(family = family, mar = c(2.2, if (ylab) 3.6 else 2.4, 0.6, 0.4), mgp = c(2.4, 0.5, 0), tcl = -0.25, las = 1,
                col.axis = "#1A1A1A", fg = "#666666", lwd = 0.6, xpd = FALSE)
  pos <- graphics::barplot(y, col = FIG_COLOURS, border = NA, ylim = c(0, top), axes = FALSE, space = 0.45)
  ticks <- pretty(c(0, top))
  graphics::abline(h = ticks, col = "#E6E6E6", lwd = 0.6)
  graphics::barplot(y, col = FIG_COLOURS, border = NA, ylim = c(0, top), axes = FALSE, space = 0.45, add = TRUE,
                    names.arg = FIG_LABELS, col.axis = "#1A1A1A")
  graphics::axis(2, at = ticks, lwd = 0.6, col = "#666666")
  if (ylab) graphics::title(ylab = "Uncovered loss (% of sum insured)", col.lab = "#1A1A1A")
  graphics::text(pos, y, sprintf("%.2f", y), pos = 3, offset = 0.3, col = "#1A1A1A", xpd = TRUE)
}

# Two printed sizes: the note (5.5 x 2.9 in, 9.5 pt, serif) and the slides
# (3.6 x 2.5 in, 11 pt, sans to match the slide font, no axis title: the
# value labels and the slide note carry the unit). The PNG copy is the note version.
save_figure <- function(summary, png_path, pdf_path, pdf_slides_path = NULL) {
  grDevices::png(png_path, width = 5.5, height = 2.9, units = "in", res = 300, pointsize = 9.5)
  plot_tail_protection(summary)
  grDevices::dev.off()
  grDevices::pdf(pdf_path, width = 5.5, height = 2.9, pointsize = 9.5, family = "Times", encoding = "WinAnsi.enc",
                 title = "Mean uncovered loss in bad evaluation seasons", timestamp = FALSE)
  plot_tail_protection(summary)
  grDevices::dev.off()
  if (!is.null(pdf_slides_path)) {
    grDevices::pdf(pdf_slides_path, width = 3.6, height = 2.5, pointsize = 11, family = "Helvetica", encoding = "WinAnsi.enc",
                   title = "Mean uncovered loss in bad evaluation seasons", timestamp = FALSE)
    plot_tail_protection(summary, family = "sans", ylab = FALSE)
    grDevices::dev.off()
  }
  invisible(c(png_path, pdf_path, pdf_slides_path))
}
