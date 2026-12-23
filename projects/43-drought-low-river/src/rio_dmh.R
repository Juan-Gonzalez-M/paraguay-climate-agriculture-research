# rio_dmh.R — empalme de la serie diaria real de la DMH (Asunción y Pilar) y diagnóstico de cambios del cero.
# Uso: Rscript src/rio_dmh.R   (desde la carpeta del proyecto). Lee la serie diaria (no incluida);
# escribe datos/asuncion.csv, datos/pilar.csv (fecha, nivel) y salidas/RIO_DMH_*.csv.
suppressMessages(library(data.table))
FUENTE <- Sys.getenv("RIVER_DAILY_CSV")   # CSV diario de la DMH, no incluido: columnas fecha, id_geo, variable, valor
if (!nzchar(FUENTE)) stop("Definir RIVER_DAILY_CSV (niveles diarios de la DMH, no redistribuidos).")
EST <- c(asuncion = "DMH-2000086218", pilar = "DMH-2000086255")
dir.create("datos", showWarnings = FALSE); dir.create("salidas", showWarnings = FALSE)

r <- fread(FUENTE)[id_geo %in% EST & variable == "nivel_rio", .(fecha = as.Date(fecha), id_geo, nivel = as.numeric(valor))]
r[, est := names(EST)[match(id_geo, EST)]]

# Duplicados: idénticos se colapsan; con valores distintos se informan y se promedian (no debería haber).
dup <- r[, .(n = .N, distintos = uniqueN(nivel), min = min(nivel), max = max(nivel)), by = .(est, fecha)][n > 1]
fwrite(dup, "salidas/RIO_DMH_DUPLICADOS.csv")
r <- r[, .(nivel = mean(nivel)), by = .(est, fecha)][order(est, fecha)]

# Cobertura y huecos por estación.
cob <- r[, {
  todos <- seq(min(fecha), max(fecha), by = "day")
  .(desde = min(fecha), hasta = max(fecha), dias_calendario = length(todos), registros = .N,
    faltantes = length(todos) - .N, faltantes_1991_2020 = sum(!todos[year(todos) %between% c(1991, 2020)] %in% fecha),
    nivel_min = min(nivel), fecha_min = fecha[which.min(nivel)], nivel_max = max(nivel), fecha_max = fecha[which.max(nivel)])
}, by = est]
fwrite(cob, "salidas/RIO_DMH_COBERTURA.csv")

# Diagnóstico del cero (1): medias por década de cada estación.
dec <- r[, .(media = round(mean(nivel), 2), p10 = round(quantile(nivel, 0.1), 2), dias = .N), by = .(est, decada = 10 * (year(fecha) %/% 10))]
fwrite(dcast(dec, decada ~ est, value.var = c("media", "p10", "dias")), "salidas/RIO_DMH_DECADAS.csv")

# Diagnóstico del cero (2): diferencia Asunción − Pilar por año. Un cambio del cero en una sola estación
# aparece como un escalón persistente en la diferencia; un cambio de régimen del río mueve las dos juntas.
w <- dcast(r, fecha ~ est, value.var = "nivel")[!is.na(asuncion) & !is.na(pilar)]
dif <- w[, .(dif_media = round(mean(asuncion - pilar), 3), dif_sd = round(sd(asuncion - pilar), 3), dias = .N), by = .(anio = year(fecha))]
dif[, salto_vs_anterior := round(dif_media - shift(dif_media), 3)]
fwrite(dif, "salidas/RIO_DMH_DIF_ASU_PIL.csv")

for (e in names(EST)) fwrite(r[est == e, .(fecha, nivel)], file.path("datos", paste0(e, ".csv")))
cat("Escrito datos/asuncion.csv y datos/pilar.csv\n"); print(cob)
cat("Duplicados:", nrow(dup), "fechas; con valores distintos:", nrow(dup[distintos > 1]), "\n")
cat("Años con salto de la diferencia Asu−Pil > 0,3 m:\n"); print(dif[abs(salto_vs_anterior) > 0.3])

# Diagnóstico del cero (3): la diferencia Asu−Pil depende del caudal (remanso del Paraná en Pilar), así que se
# limpia del nivel con un polinomio en Pilar estimado en 1991–2020 y se mira el residuo medio por año y su
# media móvil de 5 años antes y después de cada año. Un cambio del cero dejaría un escalón persistente.
fit <- lm(I(asuncion - pilar) ~ poly(pilar, 3, raw = TRUE), data = w[year(fecha) %between% c(1991, 2020)])
w[, res := (asuncion - pilar) - predict(fit, newdata = w)]
ra <- w[, .(res = mean(res)), by = .(anio = year(fecha))]
ra[, `:=`(antes5 = frollmean(res, 5), despues5 = rev(frollmean(rev(res), 5)))]
ra[, escalon := round(shift(despues5, -1) - antes5, 3)]  # media de t+1..t+5 menos media de t-4..t
fwrite(ra[, lapply(.SD, function(v) if (is.numeric(v)) round(v, 3) else v)], "salidas/RIO_DMH_RESIDUO_ASU_PIL.csv")
cat("R2 de la relación Asu−Pil con el nivel de Pilar (1991–2020):", round(summary(fit)$r.squared, 3), "\n")
cat("Escalones del residuo > 0,25 m (posible cambio del cero en una estación):\n"); print(ra[abs(escalon) > 0.25])
