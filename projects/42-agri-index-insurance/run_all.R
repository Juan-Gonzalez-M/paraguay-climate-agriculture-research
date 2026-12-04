#!/usr/bin/env Rscript
# Reproduces every table and figure in results/ from the inputs in data/derived.
#
# Usage (from the project root):
#   Rscript run_all.R                      # default: --from-derived
#   Rscript run_all.R --source-dir=DIR     # first rebuild data/derived from the
#                                          # full source files in DIR (see
#                                          # code/prepare_inputs.R), then run
#
# Steps: (optional) prepare inputs -> verify inputs against data/MANIFEST.csv
# -> analysis -> results/tables and results/figures -> post-hoc diagnostics
# (code/R/diagnostics.R) -> independent Python
# verifier. The analysis uses base R only; renv pins only the test
# dependencies. The public downloaders in data/download are an audit path
# and are not run here.
#
# Offline by design: this script never activates renv and never uses the
# network. Under `Rscript --vanilla run_all.R` the project .Rprofile (which
# sources renv/activate.R) is skipped, so nothing is downloaded. Without
# --vanilla, .Rprofile activates renv before this script starts, and renv may
# then try to download itself; that happens outside this script.

root <- normalizePath(".", mustWork = TRUE)
if (!file.exists(file.path(root, "code", "R", "index_insurance.R"))) stop("Run from the project root.")

args <- commandArgs(trailingOnly = TRUE)
source_arg <- grep("^--source-dir=", args, value = TRUE)
options(stringsAsFactors = FALSE)
source(file.path(root, "code", "R", "io.R"))
source(file.path(root, "code", "R", "index_insurance.R"))
source(file.path(root, "code", "R", "diagnostics.R"))

# 1. Optional rebuild of the derived inputs from the full source files.
if (length(source_arg) || nzchar(Sys.getenv("PAII_SOURCE_DIR"))) {
  status <- system2(file.path(R.home("bin"), "Rscript"), c(file.path("code", "prepare_inputs.R"), source_arg))
  if (status != 0) stop("prepare_inputs.R failed")
} else {
  message("run_all: --from-derived (using data/derived as distributed)")
}

# 2. Inputs, checked against data/MANIFEST.csv.
man <- check_derived_inputs(root)
inputs <- lapply(file.path(root, DERIVED_FILES), read_input)
names(inputs) <- names(DERIVED_FILES)
# The first row of row_accounting.csv is the row count of the full MAG source
# file, a constant documented in data/MANIFEST.csv (not recomputed from the
# derived file, which only holds the selected rows).
mag_full_rows <- as.integer(man["mag", "source_rows"])

# 3. Analysis.
res <- run_analysis(inputs, mag_full_rows)

# 4. Outputs.
tab <- file.path(root, "results", "tables")
fig <- file.path(root, "results", "figures")
dir.create(tab, recursive = TRUE, showWarnings = FALSE)
dir.create(fig, recursive = TRUE, showWarnings = FALSE)
write_table(data.frame(role = names(DERIVED_FILES), file = unname(DERIVED_FILES), rows = as.integer(man$rows),
                       sha256 = sha256_file(file.path(root, DERIVED_FILES))), tab, "input_manifest.csv")
for (nm in c("calendar_validation", "mag_source_selection", "department_support", "index_normalization",
             "contract_parameters", "yield_trends", "contract_calibration", "season_classification",
             "metrics_summary", "evaluation_panel", "metrics_by_season", "sensitivity_excl_2021_22",
             "row_accounting")) {
  write_table(res[[nm]], tab, paste0(nm, ".csv"))
}
# Post-hoc diagnostics (v1.1.0; not part of the pre-specified contract):
# construction of the published MAG series and sensitivity of the primary
# estimand to the loss benchmark. See code/R/diagnostics.R.
diag <- run_diagnostics(res, inputs)
for (nm in names(diag)) write_table(diag[[nm]], tab, paste0(nm, ".csv"))
save_figure(res$metrics_summary, file.path(fig, "tail_protection_bad_seasons.png"),
            file.path(fig, "tail_protection_bad_seasons.pdf"),
            file.path(fig, "tail_protection_bad_seasons_slides.pdf"))
# Session information; the time-zone code line is omitted (it carries no
# information about the analysis and trips the publication word filter), and
# the BLAS/LAPACK lines keep only the library file name, not its directory.
si <- utils::capture.output(utils::sessionInfo())
lib_line <- grepl("^(BLAS|LAPACK):", si)
si[lib_line] <- gsub("/[^[:space:];]*/", "", si[lib_line])
si <- sub("[[:space:]]+$", "", si)  # no trailing whitespace
writeLines(si[!grepl("^tzcode source", si)], file.path(tab, "session_info.txt"))
cat("Analysis done: training", res$n_train, "evaluation", res$n_eval, "department-seasons\n")

# 5. Independent verifier (Python standard library).
py <- Sys.which("python3")
if (nzchar(py)) {
  status <- system2(py, c("-I", file.path("code", "verify_independent.py"), "--root", shQuote(root)))
  if (status != 0) stop("Independent verifier failed")
} else {
  message("run_all: python3 not found; independent verifier NOT run")
}
