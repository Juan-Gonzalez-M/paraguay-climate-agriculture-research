#!/usr/bin/env Rscript
# Audit path for the CHIRPS precipitation input (not run by run_all.R).
#
# Downloads CHIRPS v3.0 monthly rasters (Latin America tiles) for December,
# January and February, and the INE 2022 department boundaries, and computes
# the area-weighted mean precipitation (mm) of each department and month in
# the long format of data/derived/chirps_precipitation_dec_feb.csv.
#
# Usage (from the project root; requires the optional packages terra,
# exactextractr and sf):
#   Rscript data/download/chirps.R [--from=1981] [--to=2026] [--compare]
#
# Files are stored in data/download/raw/ (not versioned); the SHA-256 of every
# raster used is written to data/download/raw/chirps_sha256.csv so that a
# rebuild can be tied to exact source bytes. The output is written to
# data/download/raw/chirps_precipitation_dec_feb.rebuilt.csv; it never
# replaces the distributed derived file. --compare reports the largest
# absolute difference with the distributed file per department.
#
# Method (as used for the distributed file):
#   - each raster is cropped to the bounding box of the boundaries plus 0.1
#     degrees; negative values (no-data codes) are set to NA;
#   - exactextractr::exact_extract(..., "weighted_mean", weights = "area")
#     gives the mean of the cells covering each department, weighted by the
#     exact covered area;
#   - id_geo is "PY-" followed by the two-digit INE department code (00 is
#     Asuncion).
# Unverified end to end in this repository: CHIRPS releases can be
# reprocessed, so a rebuild may differ from the distributed vintage.

CHIRPS_BASE <- "https://data.chc.ucsb.edu/products/CHIRPS/v3.0/monthly/latam/tifs/"
BOUNDARIES_URL <- "https://www.datos.gov.py/sites/default/files/DEPARTAMENTOS_PY_CNPV2022.geojson"
BOUNDARIES_SHA256 <- "43ef72cc53f471f8852e3efd79ff9b0e859aff4ae5c568c38ca058de44153846"
SOURCE_LABEL <- "CHC CHIRPS v3.0 (agregado propio)"

args <- commandArgs(trailingOnly = TRUE)
arg_int <- function(name, default) {
  hit <- grep(paste0("^--", name, "="), args, value = TRUE)
  if (length(hit)) as.integer(sub(paste0("^--", name, "="), "", hit[[1]])) else default
}
root <- normalizePath(".", mustWork = TRUE)
if (!file.exists(file.path(root, "code", "R", "io.R"))) stop("Run from the project root.")
source(file.path(root, "code", "R", "io.R"))
for (p in c("terra", "exactextractr", "sf")) if (!requireNamespace(p, quietly = TRUE)) stop("Install the optional package ", p, ".")

raw <- file.path(root, "data", "download", "raw")
dir.create(file.path(raw, "chirps"), recursive = TRUE, showWarnings = FALSE)
fetch <- function(url, dest) {
  if (!file.exists(dest)) utils::download.file(url, dest, mode = "wb", quiet = TRUE)
  dest
}

geo_path <- fetch(BOUNDARIES_URL, file.path(raw, "DEPARTAMENTOS_PY_CNPV2022.geojson"))
if (unname(sha256_file(geo_path)) != BOUNDARIES_SHA256) stop("Boundary file SHA-256 differs from the expected vintage.")
dep <- sf::st_read(geo_path, quiet = TRUE)
if (!"DPTO" %in% names(dep)) stop("Boundary file lacks the DPTO column.")
dep$id_geo <- paste0("PY-", sprintf("%02d", as.integer(dep$DPTO)))
dep <- sf::st_transform(dep, 4326)
bb <- sf::st_bbox(dep)
ext <- terra::ext(bb[["xmin"]] - 0.1, bb[["xmax"]] + 0.1, bb[["ymin"]] - 0.1, bb[["ymax"]] + 0.1)

years <- seq(arg_int("from", 1981), arg_int("to", 2026))
grid <- expand.grid(month = c(1L, 2L, 12L), year = years)
out <- list(); hashes <- list()
for (i in seq_len(nrow(grid))) {
  y <- grid$year[i]; m <- grid$month[i]
  name <- sprintf("chirps-v3.0.%d.%02d.tif", y, m)
  dest <- file.path(raw, "chirps", name)
  ok <- tryCatch({ fetch(paste0(CHIRPS_BASE, name), dest); TRUE }, error = function(e) FALSE)
  if (!ok) { message("not available: ", name); next }
  hashes[[length(hashes) + 1]] <- data.frame(file = name, sha256 = unname(sha256_file(dest)))
  r <- terra::crop(terra::rast(dest), ext)
  r[r < 0] <- NA
  v <- exactextractr::exact_extract(r, dep, "weighted_mean", weights = "area", progress = FALSE)
  out[[length(out) + 1]] <- data.frame(
    fecha = as.Date(sprintf("%d-%02d-01", y, m)), id_geo = dep$id_geo, nivel_geo = "departamento",
    variable = "precipitacion", valor = as.numeric(v), unidad = "mm", fuente = SOURCE_LABEL,
    frecuencia = "mensual", periodo_publicado = sprintf("%d.%02d", y, m), flag = NA_character_,
    archivo_origen = paste0("chc/monthly_latam/", name), stringsAsFactors = FALSE)
}
x <- do.call(rbind, out)
x <- x[order(x$id_geo, x$fecha), ]
utils::write.csv(do.call(rbind, hashes), file.path(raw, "chirps_sha256.csv"), row.names = FALSE)
dest <- file.path(raw, "chirps_precipitation_dec_feb.rebuilt.csv")
utils::write.csv(x, dest, row.names = FALSE, na = "NA", fileEncoding = "UTF-8")
message("Wrote ", nrow(x), " rows to data/download/raw/chirps_precipitation_dec_feb.rebuilt.csv")

if ("--compare" %in% args) {
  old <- read_input(file.path(root, DERIVED_FILES[["chirps"]]))
  k <- paste(old$id_geo, old$fecha)
  new <- x[match(k, paste(x$id_geo, as.character(x$fecha))), ]
  d <- abs(new$valor - old$valor)
  message(sprintf("Matched %d of %d distributed rows; max |difference| %.6g mm.", sum(!is.na(d)), nrow(old), max(d, na.rm = TRUE)))
  print(tapply(d, old$id_geo, max, na.rm = TRUE))
}
