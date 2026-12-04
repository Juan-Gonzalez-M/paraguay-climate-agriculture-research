#!/usr/bin/env Rscript
# Audit path for the MODIS NDVI input (not run by run_all.R).
#
# Aggregates the MOD13A3 v061 monthly GeoTIFFs delivered by an AppEEARS area
# request (see data/download/README.md) to Paraguayan departments, in the long
# format of data/derived/modis_ndvi_nov_jan.csv (months November, December and
# January).
#
# Usage (from the project root; requires terra, exactextractr and sf):
#   Rscript data/download/modis.R --dir=DIR [--compare]
# DIR holds the AppEEARS GeoTIFFs. The file names must contain the layer name
# ("_NDVI_" or "_pixel_reliability_") and the acquisition date as "doyYYYYDDD",
# as AppEEARS writes them. The department boundaries are taken from
# data/download/raw/ (downloaded by chirps.R, or here if missing).
#
# Method (as used for the distributed file):
#   - NDVI = stored value x 1e-4; the fill value -3000 is set to NA;
#   - pixels whose pixel_reliability is not 0 (good) or 1 (marginal) are set
#     to NA;
#   - area-weighted mean over each department with
#     exactextractr::exact_extract(..., "weighted_mean", weights = "area").
# Output: data/download/raw/modis_ndvi_nov_jan.rebuilt.csv (never replaces the
# distributed derived file). Unverified end to end in this repository.

BOUNDARIES_URL <- "https://www.datos.gov.py/sites/default/files/DEPARTAMENTOS_PY_CNPV2022.geojson"
BOUNDARIES_SHA256 <- "43ef72cc53f471f8852e3efd79ff9b0e859aff4ae5c568c38ca058de44153846"
SOURCE_LABEL <- "NASA LP DAAC MOD13A3 v061 vía AppEEARS (agregado propio)"

args <- commandArgs(trailingOnly = TRUE)
dir_arg <- sub("^--dir=", "", grep("^--dir=", args, value = TRUE))
if (!length(dir_arg) || !dir.exists(dir_arg[[1]])) stop("Give the AppEEARS GeoTIFF directory with --dir=DIR.")
root <- normalizePath(".", mustWork = TRUE)
if (!file.exists(file.path(root, "code", "R", "io.R"))) stop("Run from the project root.")
source(file.path(root, "code", "R", "io.R"))
for (p in c("terra", "exactextractr", "sf")) if (!requireNamespace(p, quietly = TRUE)) stop("Install the optional package ", p, ".")

raw <- file.path(root, "data", "download", "raw")
dir.create(raw, recursive = TRUE, showWarnings = FALSE)
geo_path <- file.path(raw, "DEPARTAMENTOS_PY_CNPV2022.geojson")
if (!file.exists(geo_path)) utils::download.file(BOUNDARIES_URL, geo_path, mode = "wb", quiet = TRUE)
if (unname(sha256_file(geo_path)) != BOUNDARIES_SHA256) stop("Boundary file SHA-256 differs from the expected vintage.")
dep <- sf::st_read(geo_path, quiet = TRUE)
dep$id_geo <- paste0("PY-", sprintf("%02d", as.integer(dep$DPTO)))

files <- list.files(dir_arg[[1]], pattern = "\\.tif$", full.names = TRUE)
doy <- sub(".*doy(\\d{7}).*", "\\1", basename(files))
info <- data.frame(file = files, doy = doy,
                   layer = ifelse(grepl("_NDVI_", basename(files)), "ndvi",
                           ifelse(grepl("_pixel_reliability_", basename(files)), "rel", NA)),
                   stringsAsFactors = FALSE)
info <- info[!is.na(info$layer) & grepl("^\\d{7}$", info$doy), ]
info$date <- as.Date(sprintf("%s-01-01", substr(info$doy, 1, 4))) + as.integer(substr(info$doy, 5, 7)) - 1L
info <- info[as.integer(format(info$date, "%m")) %in% c(11L, 12L, 1L), ]
if (!nrow(info)) stop("No NDVI/pixel_reliability GeoTIFFs for November-January found.")

out <- list()
for (d in sort(unique(info$doy))) {
  f_ndvi <- info$file[info$doy == d & info$layer == "ndvi"]
  f_rel <- info$file[info$doy == d & info$layer == "rel"]
  if (length(f_ndvi) != 1 || length(f_rel) != 1) stop("Expected one NDVI and one reliability file for ", d)
  ndvi <- terra::rast(f_ndvi)
  rel <- terra::rast(f_rel)
  ndvi[ndvi == -3000] <- NA
  ndvi <- ndvi * 1e-4
  ndvi[!(rel %in% c(0, 1))] <- NA
  dep_r <- sf::st_transform(dep, terra::crs(ndvi))
  v <- exactextractr::exact_extract(ndvi, dep_r, "weighted_mean", weights = "area", progress = FALSE)
  date <- info$date[info$doy == d][1]
  out[[length(out) + 1]] <- data.frame(
    fecha = as.Date(format(date, "%Y-%m-01")), id_geo = dep$id_geo, nivel_geo = "departamento",
    variable = "modis_ndvi", valor = as.numeric(v), unidad = "indice", fuente = SOURCE_LABEL,
    frecuencia = "mensual", periodo_publicado = NA_character_, flag = NA_character_,
    archivo_origen = "modis", stringsAsFactors = FALSE)
}
x <- do.call(rbind, out)
x <- x[order(x$id_geo, x$fecha), ]
dest <- file.path(raw, "modis_ndvi_nov_jan.rebuilt.csv")
utils::write.csv(x, dest, row.names = FALSE, na = "NA", fileEncoding = "UTF-8")
message("Wrote ", nrow(x), " rows to data/download/raw/modis_ndvi_nov_jan.rebuilt.csv")

if ("--compare" %in% args) {
  old <- read_input(file.path(root, DERIVED_FILES[["modis"]]))
  new <- x[match(paste(old$id_geo, old$fecha), paste(x$id_geo, as.character(x$fecha))), ]
  d <- abs(new$valor - old$valor)
  message(sprintf("Matched %d of %d distributed rows; max |difference| %.6g.", sum(!is.na(d)), nrow(old), max(d, na.rm = TRUE)))
}
