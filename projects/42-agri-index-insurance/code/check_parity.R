#!/usr/bin/env Rscript
# Numerical parity of results/tables against the reference run of the
# original (Spanish-labelled) implementation.
#
# Usage (from the project root):
#   Rscript code/check_parity.R --reference=DIR [--report=results/PARITY_REPORT.md]
# or set PAII_REFERENCE_DIR. DIR holds the reference run's CSV tables. No
# reference path is stored in this repository or in the report.
#
# Tolerances, fixed before the comparison was run:
#   real-valued columns     |difference| <= 1e-10 (absolute); missing values
#                           must coincide
#   integers, logicals, keys and strings: exact, after mapping the English
#                           labels to the reference labels listed below
#   same number of rows and columns, same row order.
# Not compared: session information, run log, hash list and input manifests
# (they carry dates and local paths). The figure is regenerated from
# metrics_summary.csv, which is compared.

args <- commandArgs(trailingOnly = TRUE)
get_arg <- function(name, default = NA_character_) {
  hit <- grep(paste0("^--", name, "="), args, value = TRUE)
  if (length(hit)) sub(paste0("^--", name, "="), "", hit[[1]]) else default
}
ref_dir <- get_arg("reference", Sys.getenv("PAII_REFERENCE_DIR", unset = NA_character_))
if (is.na(ref_dir) || !dir.exists(ref_dir)) stop("Give the reference run directory with --reference=DIR or PAII_REFERENCE_DIR.")
report <- get_arg("report", file.path("results", "PARITY_REPORT.md"))
tab <- file.path("results", "tables")
TOL <- 1e-10

contract_map <- c(no_cover = "sin_cobertura", rain_dec_feb = "lluvia_dic_feb",
                  ndvi_nov_jan = "ndvi_nov_ene", combined_15_15 = "combinado_15_15")
# Local acquisition-batch prefix removed from provenance strings in data/derived.
strip_prefix <- function(x) gsub("input/acquisition_candidates/[^/\",]+/", "", x)
# Every folder before the workbook file name (keeps "<workbook>#<sheet>!...").
strip_folders <- function(x) sub("^[^#]*/", "", x)

# table: reference file, real-valued columns, label maps (English -> reference),
# and transformations applied to reference columns before comparison.
SPEC <- list(
  metrics_summary = list(ref = "METRICAS_RESUMEN.csv",
    real = c("mean_loss_pct", "mean_payout_pct", "mean_uncovered_loss_pct", "reduction_E_L2_pct",
             "rmse_payout_minus_loss_pct", "mean_payout_no_loss_pct", "total_payout_no_loss",
             "tail_loss_total", "tail_uncovered_loss_total", "tail_uncovered_share_pct"),
    maps = list(universe = c(all = "todas", bad = "malas"), contract = contract_map)),
  sensitivity_excl_2021_22 = list(ref = "SENSIBILIDAD_SIN_2021_22.csv",
    real = c("mean_loss_pct", "mean_payout_pct", "mean_uncovered_loss_pct", "reduction_E_L2_pct",
             "rmse_payout_minus_loss_pct", "mean_payout_no_loss_pct", "total_payout_no_loss",
             "tail_loss_total", "tail_uncovered_loss_total", "tail_uncovered_share_pct"),
    maps = list(universe = c(all_excl_2021_22 = "todas_sin_2021_22", bad_excl_2021_22 = "malas_sin_2021_22"),
                contract = contract_map)),
  season_classification = list(ref = "CLASIFICACION_CAMPANIAS.csv", real = "weighted_mean_loss_pct"),
  contract_calibration = list(ref = "CALIBRACION_CONTRATOS.csv",
    real = c("mean_gross_payout_train", "budget_scale", "target_mean_payout", "max_normalized_payout"),
    maps = list(contract = contract_map)),
  contract_parameters = list(ref = "PARAMETROS_CONTRATOS.csv", real = "value",
    maps = list(parameter = c(train_start = "corte_entrenamiento_inicial", train_end = "corte_entrenamiento_final",
                              eval_start = "corte_evaluacion_inicial", eval_end = "corte_evaluacion_final",
                              trigger_quantile = "cuantil_gatillo", rain_threshold_z = "umbral_lluvia_z",
                              ndvi_threshold_z = "umbral_ndvi_z", target_mean_budget = "presupuesto_medio_objetivo"))),
  department_support = list(ref = "SOPORTE_DEPARTAMENTAL.csv",
    maps = list(reason = c(nine_training_seasons = "nueve_campanias_entrenamiento",
                           incomplete_training_history = "historia_entrenamiento_incompleta"))),
  row_accounting = list(ref = "CONTABILIDAD_FILAS.csv",
    maps = list(step = c(mag_rows_full_source = "filas_MAG_total",
                         mag_soy_department_selected_book = "filas_MAG_soja_departamental_libro_seleccionado",
                         mag_duplicates_collapsed = "duplicados_MAG_colapsados", panel_with_climate = "panel_con_clima",
                         train = "entrenamiento", eval = "evaluacion", bad_seasons = "campanias_malas"))),
  evaluation_panel = list(ref = "PANEL_EVALUACION_CONTRATOS.csv",
    real = c("area_ha", "yield_kg_ha", "counterfactual_yield_kg_ha", "loss_pct", "payout_pct", "uncovered_loss_pct"),
    maps = list(contract = contract_map)),
  metrics_by_season = list(ref = "METRICAS_POR_CAMPANIA.csv",
    real = c("weighted_mean_loss_pct", "weighted_mean_payout_pct", "weighted_mean_uncovered_loss_pct"),
    maps = list(contract = contract_map)),
  yield_trends = list(ref = "TENDENCIAS_CONTRAFACTUALES.csv", real = c("intercept", "annual_slope")),
  index_normalization = list(ref = "NORMALIZACION_INDICES.csv", real = c("train_mean", "train_sd"),
    maps = list(variable = c(rain_mm_dec_feb = "lluvia_mm_dic_feb", ndvi_nov_jan = "ndvi_nov_ene"))),
  calendar_validation = list(ref = "VALIDACION_CALENDARIO.csv",
    maps = list(window = c(rain_dec_feb = "lluvia_dic_feb", ndvi_nov_jan = "ndvi_nov_ene"),
                # v1.1.0 renamed the rain status: the window overlaps the harvest
                # months but is not contained in the harvest window. The
                # reference label is mapped to the new one.
                status = c(month_overlap_with_harvest_dec_mar_not_contained = "contenida_en_cosecha_publicada_dic_mar",
                           early_signal_nov_jan_not_certified_stage = "senal_anticipada_nov_ene_no_etapa_certificada")),
    ref_transform = list(fuente = strip_prefix)),
  mag_source_selection = list(ref = "SELECCION_FUENTE_MAG.csv",
    # Since v1.1.0 the workbooks are named by their public file name, sheet
    # and cell; the reference strings carry local folders, removed here.
    ref_transform_by_col = list(selected_source = strip_folders, excluded_source = strip_folders),
    maps = list(reason = c("Duplicate or version disposition is not inferred from equal values; pre-specified historical workbook" =
                           "No se infiere disposición de duplicados o versiones por igualdad de valores; libro histórico preespecificado")))
)

read_chr <- function(p) utils::read.csv(p, check.names = FALSE, encoding = "UTF-8", colClasses = "character",
                                        na.strings = character())

results <- list()
for (nm in names(SPEC)) {
  s <- SPEC[[nm]]
  a <- read_chr(file.path(tab, paste0(nm, ".csv")))
  b <- read_chr(file.path(ref_dir, s$ref))
  problems <- character()
  max_abs <- 0
  if (ncol(a) != ncol(b)) problems <- c(problems, sprintf("columns %d vs %d", ncol(a), ncol(b)))
  if (nrow(a) != nrow(b)) problems <- c(problems, sprintf("rows %d vs %d", nrow(a), nrow(b)))
  if (!length(problems)) {
    for (j in seq_along(a)) {
      col <- names(a)[j]
      x <- a[[j]]
      y <- b[[j]]
      if (!is.null(s$ref_transform[[names(b)[j]]])) y <- s$ref_transform[[names(b)[j]]](y)
      if (!is.null(s$ref_transform_by_col[[col]])) y <- s$ref_transform_by_col[[col]](y)
      if (!is.null(s$maps[[col]])) {
        m <- s$maps[[col]]
        if (!all(x %in% names(m))) problems <- c(problems, sprintf("%s: unmapped labels %s", col, paste(setdiff(x, names(m)), collapse = ",")))
        x <- unname(m[x])
      }
      if (col %in% s$real) {
        xn <- suppressWarnings(as.numeric(x))
        yn <- suppressWarnings(as.numeric(y))
        if (!identical(is.na(xn), is.na(yn))) {
          problems <- c(problems, sprintf("%s: missing values differ", col))
          next
        }
        ok <- !is.na(xn)
        dmax <- if (any(ok)) max(abs(xn[ok] - yn[ok])) else 0
        max_abs <- max(max_abs, dmax)
        if (dmax > TOL) problems <- c(problems, sprintf("%s: max |diff| %.3g > %.0e", col, dmax, TOL))
      } else {
        bad <- which(x != y)
        if (length(bad)) problems <- c(problems, sprintf("%s: %d exact mismatches (first row %d: '%s' vs '%s')",
                                                         col, length(bad), bad[1], x[bad[1]], y[bad[1]]))
      }
    }
  }
  results[[nm]] <- data.frame(table = paste0(nm, ".csv"), reference = s$ref, rows = nrow(a), columns = ncol(a),
                              real_columns = length(s$real), max_abs_diff = max_abs,
                              status = if (length(problems)) "FAIL" else "PASS",
                              detail = if (length(problems)) paste(problems, collapse = "; ") else "",
                              stringsAsFactors = FALSE)
}
res <- do.call(rbind, results)
print(res[, c("table", "rows", "max_abs_diff", "status")], row.names = FALSE)

fmt <- function(v) ifelse(v == 0, "0", sprintf("%.2e", v))
lines <- c(
  "# Parity report",
  "",
  sprintf("Generated by `code/check_parity.R` on %s with %s.", format(Sys.time(), "%Y-%m-%d %H:%M %Z"), R.version.string),
  "",
  "Comparison of `results/tables/` with the reference run of the original implementation",
  "(Spanish column names and labels; the reference location is not recorded here).",
  "Tolerances fixed before running: real-valued columns |difference| <= 1e-10 (absolute) with identical",
  "missing values; integers, logicals, keys and strings exact after label mapping; same rows, columns and",
  "row order. Provenance strings of the reference are compared after removing the local",
  "acquisition-batch directory prefix that is also removed in `data/derived/`.",
  "Not compared: session information, run log, hash list and input manifests (dates and local paths).",
  "The figure is regenerated from `metrics_summary.csv`.",
  "",
  "| Table | Reference table | Rows | Columns | Real-valued columns | Max abs. difference | Status |",
  "|---|---|---:|---:|---:|---:|---|",
  sprintf("| %s | %s | %d | %d | %d | %s | %s |", res$table, res$reference, res$rows, res$columns,
          res$real_columns, fmt(res$max_abs_diff), res$status),
  "",
  sprintf("Overall: **%s** (%d of %d tables pass).", if (all(res$status == "PASS")) "PASS" else "FAIL",
          sum(res$status == "PASS"), nrow(res))
)
if (any(res$status == "FAIL")) lines <- c(lines, "", "## Failures", "", sprintf("- %s: %s", res$table[res$status == "FAIL"], res$detail[res$status == "FAIL"]))
writeLines(lines, report)
if (any(res$status == "FAIL")) quit(save = "no", status = 1)
