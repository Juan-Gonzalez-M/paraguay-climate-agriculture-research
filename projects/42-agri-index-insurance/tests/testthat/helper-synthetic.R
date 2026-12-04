# Loads the analysis functions and builds SYNTHETIC long-format inputs.
# No real data is used in the tests.
local({
  root <- normalizePath(file.path(testthat::test_path(), "..", ".."))
  source(file.path(root, "code", "R", "io.R"), local = globalenv())
  source(file.path(root, "code", "R", "index_insurance.R"), local = globalenv())
  source(file.path(root, "code", "R", "diagnostics.R"), local = globalenv())
})

synthetic_long <- function(dates, geo, variable, value, archivo = "synthetic") {
  data.frame(fecha = dates, id_geo = geo, nivel_geo = "departamento", variable = variable, valor = value,
             unidad = "x", fuente = "synthetic", frecuencia = "mensual", periodo_publicado = NA,
             flag = NA, archivo_origen = archivo, stringsAsFactors = FALSE)
}

# Deterministic synthetic inputs: `geos` departments, seasons 2007-2024.
# Department i gets a smooth yield trend plus a cyclical shock; climate
# signals co-move with the shock so that triggers fire in some seasons.
synthetic_inputs <- function(geos = c("PY-91", "PY-92", "PY-93"), seasons = 2007:2024) {
  mag <- list(); chirps <- list(); modis <- list()
  for (i in seq_along(geos)) {
    g <- geos[i]
    shock <- sin(seasons * (1.3 + 0.2 * i))
    yield <- 2000 + 40 * (seasons - 2007) + 400 * shock
    area <- 1000 * i + 10 * (seasons - 2007)
    cell <- paste0(MAG_BOOK, "R", seq_along(seasons), "C", i)
    mag[[length(mag) + 1]] <- synthetic_long(sprintf("%d-07-01", seasons), g, "soja_rendimiento", yield, cell)
    mag[[length(mag) + 1]] <- synthetic_long(sprintf("%d-07-01", seasons), g, "soja_superficie", area, cell)
    for (s in seasons) {
      sh <- sin(s * (1.3 + 0.2 * i))
      chirps[[length(chirps) + 1]] <- synthetic_long(
        c(sprintf("%d-12-01", s), sprintf("%d-01-01", s + 1), sprintf("%d-02-01", s + 1)), g, "precipitacion",
        c(150, 160, 170) + 60 * sh + c(0, 5, -5) * i)
      modis[[length(modis) + 1]] <- synthetic_long(
        c(sprintf("%d-11-01", s), sprintf("%d-12-01", s), sprintf("%d-01-01", s + 1)), g, "modis_ndvi",
        c(0.6, 0.62, 0.64) + 0.05 * cos(s * (0.9 + 0.1 * i)) + 0.03 * sh)
    }
  }
  calendar <- data.frame(cultivo = c("soja", "soja"), temporada = c("zafra", "zafra"),
                         etapa = c("siembra", "cosecha"), mes_inicio = c(8L, 12L), mes_fin = c(11L, 3L),
                         documento = c("synthetic.pdf", "synthetic.pdf"), stringsAsFactors = FALSE)
  list(mag = do.call(rbind, mag), chirps = do.call(rbind, chirps), modis = do.call(rbind, modis), calendar = calendar)
}
