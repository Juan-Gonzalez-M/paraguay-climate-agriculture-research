# Diagnostic of common-factor transitions in the MAG department series (added 2026-11-29; not part of the
# original research record). For each variable (soja_rendimiento, soja_superficie) and each transition from
# season c-1 to season c, it computes the ratio value(c) / value(c-1) for every department with a positive
# value in both seasons, and reports the number of departments, minimum, median and maximum ratio, and the
# dispersion, defined as (maximum ratio - minimum ratio) / median ratio (a relative range: a transition in
# which every department moves by the same factor has dispersion zero up to rounding).
# Thresholds, fixed before looking at the re-estimation: a transition is marked as a common factor when its
# dispersion is below 0.01 (factor_comun) and, strictly, below 1e-6 (factor_comun_estricto); at least three
# departments are required. The column deptos_dentro_1pct counts departments whose ratio lies within 1% of the
# median ratio; it is informative only (it shows transitions where most, but not all, departments share a
# factor) and does not enter any marking.
# Columns appended after the second review (2026-11-29; earlier columns unchanged): deptos_dentro_1pct_ids lists
# those departments and dispersion_dentro_1pct is their own relative range (maximum - minimum) / median;
# casi_asignada marks an unmarked yield or area transition with at least three matched departments in which
# at least 75% of them lie within 1% of the median and those departments have a relative range below 0.01
# (rule set after the second review pointed to 2010/11->2011/12; descriptive, used only by the partial-allocation
# sensitivity). factor_comun_rendimiento,
# factor_comun_superficie, factor_comun_conjunta (both) and factor_comun_union (either) repeat the 0.01
# marking of the two variables at the level of the transition (same value in both rows of a transition; a
# variable without a row for that transition counts as unmarked).
# The pattern is consistent with proportional allocation or projection by the publisher; the cause is not
# established by the source. Season c is the year of `fecha` (season c/c+1), as in sequia_soja_v3.R; copies of
# the same department-season-variable from the two overlapping MAG books are collapsed only when equal.
# Usage: Rscript diagnostico_asignacion_mag.R <mag.csv> <output dir>
args <- commandArgs(TRUE); stopifnot(length(args) == 2L)
out <- args[[2]]; dir.create(out, recursive = TRUE, showWarnings = FALSE)
UMBRAL <- 0.01; UMBRAL_ESTRICTO <- 1e-6; MIN_DEPTOS <- 3L
mag <- utils::read.csv(args[[1]], stringsAsFactors = FALSE, encoding = "UTF-8")
mag <- mag[mag$nivel_geo == "departamento" & mag$variable %in% c("soja_rendimiento", "soja_superficie"), ]
mag$c <- as.integer(substr(mag$fecha, 1, 4))
clave <- paste(mag$id_geo, mag$c, mag$variable)
distintos <- tapply(mag$valor, clave, function(v) length(unique(round(v, 6))))
if (any(distintos > 1L)) stop("MAG books disagree for: ", paste(names(distintos)[distintos > 1L], collapse = "; "))
mag <- mag[!duplicated(clave) & !is.na(mag$valor) & mag$valor > 0, ]
etiqueta <- function(cc) paste0(cc, "/", substr(cc + 1L, 3, 4))
filas <- list()
for (v in sort(unique(mag$variable))) {
  x <- mag[mag$variable == v, ]
  for (cc in sort(unique(x$c))) {
    a <- x[x$c == cc, c("id_geo", "valor")]; b <- x[x$c == cc - 1L, c("id_geo", "valor")]
    z <- merge(a, b, by = "id_geo", suffixes = c("_c", "_prev"))
    if (nrow(z) == 0L) next
    r <- z$valor_c / z$valor_prev; med <- stats::median(r); disp <- (max(r) - min(r)) / med
    filas[[length(filas) + 1L]] <- data.frame(variable = v, c_desde = cc - 1L, c_hasta = cc, campania_desde = etiqueta(cc - 1L),
      campania_hasta = etiqueta(cc), n_deptos = nrow(z), ratio_min = min(r), ratio_mediana = med, ratio_max = max(r), dispersion = disp,
      deptos_dentro_1pct = sum(abs(r / med - 1) < 0.01), umbral = UMBRAL, umbral_estricto = UMBRAL_ESTRICTO,
      factor_comun = nrow(z) >= MIN_DEPTOS & disp < UMBRAL, factor_comun_estricto = nrow(z) >= MIN_DEPTOS & disp < UMBRAL_ESTRICTO,
      deptos = paste(sort(z$id_geo), collapse = ";"),
      deptos_dentro_1pct_ids = paste(sort(z$id_geo[abs(r / med - 1) < 0.01]), collapse = ";"),
      dispersion_dentro_1pct = { ri <- r[abs(r / med - 1) < 0.01]; if (length(ri)) (max(ri) - min(ri)) / stats::median(ri) else NA_real_ })
  }
}
res <- do.call(rbind, filas)
res$casi_asignada <- !res$factor_comun & res$n_deptos >= MIN_DEPTOS & res$deptos_dentro_1pct / res$n_deptos >= 0.75 &
  !is.na(res$dispersion_dentro_1pct) & res$dispersion_dentro_1pct < UMBRAL
marca <- function(v) { z <- res[res$variable == v & res$factor_comun, ]; res$c_hasta %in% z$c_hasta }
res$factor_comun_rendimiento <- marca("soja_rendimiento"); res$factor_comun_superficie <- marca("soja_superficie")
res$factor_comun_conjunta <- res$factor_comun_rendimiento & res$factor_comun_superficie
res$factor_comun_union <- res$factor_comun_rendimiento | res$factor_comun_superficie
utils::write.csv(res, file.path(out, "mag_asignacion.csv"), row.names = FALSE)
print(res[res$factor_comun | res$casi_asignada, c("variable", "campania_desde", "campania_hasta", "n_deptos", "ratio_min", "ratio_max", "dispersion",
  "factor_comun_estricto", "casi_asignada", "deptos_dentro_1pct", "dispersion_dentro_1pct")], digits = 6)
