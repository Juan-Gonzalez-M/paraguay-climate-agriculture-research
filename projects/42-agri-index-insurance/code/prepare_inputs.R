#!/usr/bin/env Rscript
# Builds the four derived inputs in data/derived/ from the full long-format
# source files, deterministically, and checks them against data/MANIFEST.csv.
#
# Usage (from the project root):
#   Rscript code/prepare_inputs.R --source-dir=DIR [--write-manifest]
# or set the environment variable PAII_SOURCE_DIR. DIR must contain the four
# full files named in the `source_file` column of data/MANIFEST.csv. When no
# source directory is given, nothing is done: the distributed derived files
# are used as they are.
#
# Selection rules (one per input; nothing else is changed):
#   mag      nivel_geo == "departamento", variable in {soja_rendimiento,
#            soja_superficie}, archivo_origen inside the pre-specified MAG
#            workbook "1 - SERIEHISTORICA_16_principales.xlsx", sheet SOJA
#   chirps   nivel_geo == "departamento", variable == "precipitacion",
#            months December, January, February (all years)
#   modis    nivel_geo == "departamento", variable == "modis_ndvi",
#            months November, December, January (all years)
#   calendar cultivo == "soja", temporada == "zafra"
# Selected lines are copied byte for byte from the source file, except that
# the local acquisition-batch prefix of the provenance columns
# (archivo_origen, documento) is removed, so that provenance reads
# "mag/cultivos_tres_departamentos/...xlsx#SOJA!R12C3" instead of a local
# directory path. The script checks that, after re-reading, every other column
# is identical to the selected source rows.
#
# --write-manifest rewrites data/MANIFEST.csv from the files just built (use
# only when a new source vintage is deliberately adopted).

args <- commandArgs(trailingOnly = TRUE)
get_arg <- function(name) {
  hit <- grep(paste0("^--", name, "="), args, value = TRUE)
  if (length(hit)) sub(paste0("^--", name, "="), "", hit[[1]]) else NA_character_
}
root <- normalizePath(".", mustWork = TRUE)
if (!file.exists(file.path(root, "code", "R", "io.R"))) stop("Run from the project root.")
source(file.path(root, "code", "R", "io.R"))
source(file.path(root, "code", "R", "index_insurance.R"))

source_dir <- get_arg("source-dir")
if (is.na(source_dir)) source_dir <- Sys.getenv("PAII_SOURCE_DIR", unset = NA_character_)
write_manifest <- "--write-manifest" %in% args
if (is.na(source_dir) || !nzchar(source_dir)) {
  message("prepare_inputs: no --source-dir / PAII_SOURCE_DIR given; using distributed data/derived files.")
  quit(save = "no", status = 0)
}
source_dir <- normalizePath(source_dir, mustWork = TRUE)

# Static metadata of each input (also written to data/MANIFEST.csv).
SOURCES <- data.frame(
  input = c("mag", "chirps", "modis", "calendar"),
  file = unname(DERIVED_FILES[c("mag", "chirps", "modis", "calendar")]),
  source_file = c("agro_mag_departamental.csv", "clima_chirps_precipitacion.csv",
                  "clima_modis_vegetacion.csv", "calendario_cultivos.csv"),
  url = c(
    "https://www.datos.gov.py/sites/default/files/1%20-%20SERIEHISTORICA_16_principales.xlsx",
    "https://data.chc.ucsb.edu/products/CHIRPS/v3.0/monthly/latam/tifs/",
    "https://doi.org/10.5067/MODIS/MOD13A3.061",
    "https://apps.fas.usda.gov/newgainapi/api/Report/DownloadReportByFileName?fileName=Oilseeds+and+Products+Annual_Buenos+Aires_Paraguay_PA2026-0002.pdf"
  ),
  license = c(
    "Public information of MAG under Law 5282/2014 and Decree 4064/2015 (art. 38, Annex II), which allow transformation and redistribution with attribution; cite MAG-DCEA; publisher last update unknown; no dataset-specific record found on datos.gov.py; not official and not endorsed by MAG or the Paraguayan State",
    "CHIRPS v3.0: public domain per the Climate Hazards Center, which also mentions CC BY 4.0; CC0 not verified; citation requested",
    "NASA EOSDIS data, openly shared without restriction subject to the EOSDIS Data Use and Citation Guidance; CC0 not verified; citation requested",
    "U.S. federal government report (USDA FAS GAIN), public"
  ),
  citation = c(
    "Ministerio de Agricultura y Ganaderia (MAG-DCEA), Serie historica 16 principales cultivos, hoja SOJA; datos.gov.py, accessed 2026-09-23",
    "Climate Hazards Center (2025). CHIRPS3 Data Repository. doi:10.15780/G2JQ0P; Funk et al. (2026) Sci Data 13:718; departmental area-weighted means by the author",
    "Didan, K. (2021). MOD13A3 v061 [Data set]. NASA LP DAAC. doi:10.5067/MODIS/MOD13A3.061; via AppEEARS; departmental area-weighted means by the author",
    "USDA FAS GAIN, Oilseeds and Products Annual, Paraguay, report PA2026-0002, p. 3"
  ),
  stringsAsFactors = FALSE
)

PROVENANCE_PREFIX <- "input/acquisition_candidates/[^/\",]+/"
PROVENANCE_COLUMN <- c(mag = "archivo_origen", chirps = "archivo_origen", modis = "archivo_origen", calendar = "documento")

month_of <- function(fecha) as.integer(substr(fecha, 6L, 7L))
select_rows <- function(role, x) {
  switch(role,
    mag = x$nivel_geo == "departamento" & x$variable %in% MAG_VARIABLES & is_mag_book(x$archivo_origen),
    chirps = x$nivel_geo == "departamento" & x$variable == "precipitacion" & month_of(x$fecha) %in% c(12L, 1L, 2L),
    modis = x$nivel_geo == "departamento" & x$variable == "modis_ndvi" & month_of(x$fecha) %in% c(11L, 12L, 1L),
    calendar = x$cultivo == "soja" & x$temporada == "zafra"
  )
}
read_chr <- function(p) utils::read.csv(p, check.names = FALSE, encoding = "UTF-8", colClasses = "character",
                                        na.strings = character())

# Order of operations (nothing in data/derived/ changes unless every step
# passes):
#   1. every source file must exist and, without --write-manifest, its
#      SHA-256 must match `source_sha256` in data/MANIFEST.csv;
#   2. each derived file is built in a staging directory and verified there
#      (re-read against the selected source rows; without --write-manifest,
#      rows and SHA-256 must match data/MANIFEST.csv);
#   3. only then are the staged files moved over the distributed ones.
man_old <- if (file.exists(file.path(root, "data", "MANIFEST.csv"))) read_manifest(root) else NULL
if (!write_manifest && is.null(man_old)) stop("data/MANIFEST.csv not found; rerun with --write-manifest to create it.")

# 1. Validate all inputs before anything is built.
src_paths <- file.path(source_dir, SOURCES$source_file)
missing_src <- SOURCES$source_file[!file.exists(src_paths)]
if (length(missing_src)) stop("Missing source file: ", paste(missing_src, collapse = ", "))
src_sha <- stats::setNames(unname(sha256_file(src_paths)), SOURCES$input)
if (!write_manifest) {
  m <- man_old[match(SOURCES$input, man_old$input), ]
  bad_src <- src_sha != m$source_sha256
  if (any(bad_src)) stop("Source SHA-256 differs from data/MANIFEST.csv for: ", paste(SOURCES$input[bad_src], collapse = ", "),
                         " (a different source vintage). Use --write-manifest only to adopt it deliberately.")
}

# 2. Build and verify every derived file in a staging directory.
staging <- tempfile(pattern = ".derived-staging-", tmpdir = file.path(root, "data"))
dir.create(staging)
# Steps 2 and 3 run inside tryCatch(finally = ...) so that the staging
# directory is removed whether they succeed or stop.
tryCatch({
built <- list()
for (i in seq_len(nrow(SOURCES))) {
  role <- SOURCES$input[i]
  src <- src_paths[i]
  lines <- readLines(src, encoding = "UTF-8", warn = FALSE)
  x <- read_chr(src)
  if (nrow(x) != length(lines) - 1L) stop(role, ": embedded line breaks; line-level selection is not safe")
  keep <- which(select_rows(role, x))
  if (!length(keep)) stop(role, ": selection is empty")
  out_lines <- c(lines[1], gsub(PROVENANCE_PREFIX, "", lines[keep + 1L]))
  dest <- file.path(staging, basename(SOURCES$file[i]))
  con <- file(dest, "wb")
  writeLines(enc2utf8(out_lines), con, sep = "\n", useBytes = TRUE)
  close(con)
  # Re-read and compare with the selected source rows.
  y <- read_chr(dest)
  ref <- x[keep, , drop = FALSE]
  rownames(ref) <- NULL
  pc <- PROVENANCE_COLUMN[[role]]
  ref[[pc]] <- gsub(PROVENANCE_PREFIX, "", ref[[pc]])
  if (!identical(y, ref)) stop(role, ": derived file differs from the selected source rows")
  other <- setdiff(names(x), pc)
  if (!identical(y[other], {z <- x[keep, other, drop = FALSE]; rownames(z) <- NULL; z})) stop(role, ": non-provenance columns changed")
  built[[role]] <- data.frame(input = role, rows = nrow(y), sha256 = sha256_file(dest),
                              source_rows = nrow(x), source_sha256 = src_sha[[role]], stringsAsFactors = FALSE)
  message(sprintf("prepare_inputs: %-8s %6d of %6d source rows staged for %s", role, nrow(y), nrow(x), SOURCES$file[i]))
}
built <- do.call(rbind, built)
manifest <- merge(SOURCES, built, by = "input", sort = FALSE)
manifest <- manifest[match(SOURCES$input, manifest$input),
                     c("input", "file", "rows", "sha256", "source_file", "source_rows", "source_sha256", "url", "license", "citation")]
if (!write_manifest) {
  bad_out <- manifest$sha256 != m$sha256 | as.character(manifest$rows) != m$rows
  if (any(bad_out)) stop("Derived file differs from data/MANIFEST.csv for: ", paste(manifest$input[bad_out], collapse = ", "))
}

# 3. Every check passed: replace the distributed files.
dir.create(file.path(root, "data", "derived"), recursive = TRUE, showWarnings = FALSE)
for (i in seq_len(nrow(SOURCES))) {
  staged <- file.path(staging, basename(SOURCES$file[i]))
  dest <- file.path(root, SOURCES$file[i])
  if (!file.rename(staged, dest) && !file.copy(staged, dest, overwrite = TRUE)) stop("Could not replace ", SOURCES$file[i])
}
}, finally = unlink(staging, recursive = TRUE))
if (write_manifest) {
  utils::write.csv(manifest, file.path(root, "data", "MANIFEST.csv"), row.names = FALSE)
  message("prepare_inputs: data/derived replaced; data/MANIFEST.csv written.")
} else {
  message("prepare_inputs: all derived files match data/MANIFEST.csv (derived and full-source SHA-256); data/derived replaced.")
}
