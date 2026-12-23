# bloques.R — clasificación completa (DEFINICIONES §3–§4 + agregado del 16/12/2026): BLOQUES.csv y sensibilidades
# Necesita datos/asuncion.csv y, para (d), datos/pilar.csv, con columnas fecha (AAAA-MM-DD) y nivel (m).
# Uso: Rscript src/bloques.R [--sintetico]   (desde la carpeta del proyecto). Corre sequia.R y rio_dmh.R antes.
source("src/funciones.R")
args <- commandArgs(TRUE); SINT <- "--sintetico" %in% args
OUT <- if (SINT) "salidas/sintetico" else "salidas"; dir.create(OUT, showWarnings = FALSE, recursive = TRUE)

leer_rio <- function(est) {
  if (SINT) {  # río inventado solo para probar el flujo de punta a punta
    set.seed(if (est == "asuncion") 2 else 3)
    f <- seq(as.Date("1904-01-01"), as.Date("2026-12-15"), by = "day")
    return(data.table(fecha = f, nivel = 3.5 + 1.5 * sin(2 * pi * (doy365(f) - 60) / 365) +
                        as.numeric(arima.sim(list(ar = 0.999), length(f), sd = 0.03))))
  }
  p <- file.path("datos", paste0(est, ".csv"))
  if (!file.exists(p)) return(NULL)
  fread(p)[, .(fecha = as.Date(fecha), nivel = as.numeric(nivel))]
}

asu <- leer_rio("asuncion")
if (is.null(asu)) { cat("Sin datos/asuncion.csv: no se clasifica.\n"); quit(status = 0) }
pil <- leer_rio("pilar")

sp  <- fread("salidas/spei3_ponderado_mensual.csv")[, fecha := as.Date(fecha)]
om  <- if (file.exists("datos/oni.csv")) oni_mensual(fread("datos/oni.csv")) else NULL
seq_def <- list(principal = list(u = -1.50, m = 2L), u100 = list(u = -1.00, m = 2L),
                u125 = list(u = -1.25, m = 2L), u175 = list(u = -1.75, m = 2L), ene_feb = list(u = -1.50, m = 1:2))
bs_de <- function(k) bloques_sequia(sequia_campanias(sp, seq_def[[k]]$u, seq_def[[k]]$m))

# --- diagnóstico del río: huecos, saltos de un día (posible cambio del cero), quiebre de 2020 ---
diag_rio <- function(x, est) {
  n <- preparar_nivel(x)
  d <- diff(n$nivel)
  js <- which(abs(d) >= 0.5)   # which(): con faltantes, el filtro lógico desalineaba fechas y saltos
  saltos <- data.table(fecha = n$fecha[js + 1L], salto = round(d[js], 2))
  huecos <- runs_of(is.na(n$nivel)); huecos[, `:=`(desde = n$fecha[ini], dias = fin - ini + 1)]
  m <- n[, .(media = mean(nivel, na.rm = TRUE)), by = .(per = fifelse(fecha < as.Date("2020-01-01"), "2010-2019", "2020-"))]
  list(n = n, resumen = data.table(estacion = est, desde = min(n$fecha), hasta = max(n$fecha),
                                  dias = nrow(n), interpolados = sum(n$interpolado),
                                  faltantes = sum(is.na(n$nivel)), huecos_largos = nrow(huecos),
                                  saltos_05m = nrow(saltos)),
       saltos = saltos, huecos = huecos)
}
dA <- diag_rio(asu, "asuncion"); nA <- dA$n
dP <- if (!is.null(pil)) diag_rio(pil, "pilar") else NULL
fwrite(rbind(dA$resumen, dP$resumen), file.path(OUT, "DIAG_RIO.csv"))
fwrite(rbind(dA$saltos[, est := "asuncion"], if (!is.null(dP)) dP$saltos[, est := "pilar"]), file.path(OUT, "DIAG_SALTOS.csv"))

# --- umbrales y bajantes por definición ---
uA <- list(p05 = percentil_estacional(nA, 0.05), p10 = percentil_estacional(nA, 0.10), p15 = percentil_estacional(nA, 0.15))
uP <- if (!is.null(dP)) percentil_estacional(dP$n, 0.10) else NULL
baj_defs <- list(
  principal = list(n = nA, u = uA$p10, r = "principal", f = "tramo"),
  a60       = list(n = nA, u = uA$p10, r = "a60",       f = "tramo"),
  p05       = list(n = nA, u = uA$p05, r = "principal", f = "tramo"),
  p15       = list(n = nA, u = uA$p15, r = "principal", f = "tramo"),
  pilar     = if (!is.null(uP)) list(n = dP$n, u = uP, r = "principal", f = "tramo"),
  anual     = list(n = nA, u = uA$p10, r = "anual",     f = "tramo"),
  ene_ago   = list(n = nA, u = uA$p10, r = "ene_ago",   f = "tramo"),
  recortada = list(n = nA, u = uA$p10, r = "principal", f = "recortadas"))
baj_defs <- Filter(Negate(is.null), baj_defs)
bb_de <- function(k) { d <- baj_defs[[k]]; bloques_bajante(califica_tramos(d$n, d$u, d$r), d$f) }

# registro aparte: septiembre–enero, sin los tramos que ya califican por la principal
g_pr <- califica_tramos(nA, uA$p10, "principal")[califica == TRUE, grupo]
fwrite(califica_tramos(nA, uA$p10, "sep_ene")[califica == TRUE & !grupo %in% g_pr], file.path(OUT, "BAJANTES_SEP_ENE.csv"))

# --- combinaciones: principal × principal y cada sensibilidad de a una contra la principal del otro lado ---
combos <- rbind(data.table(seq = "principal", baj = names(baj_defs)),
                data.table(seq = setdiff(names(seq_def), "principal"), baj = "principal"))
inicio_fisico <- max(min(nA$fecha), min(sp$fecha))
todo <- rbindlist(lapply(seq_len(nrow(combos)), function(i) {
  bs <- bs_de(combos$seq[i]); bb <- bb_de(combos$baj[i])
  bb <- bb[fin >= inicio_fisico]  # registro físico común: desde que hay SPEI (1981-03)
  cb <- combinar_bloques(bs, bb)
  if (!nrow(cb)) return(NULL)   # la combinación sigue en COMBOS (piezas.rds) y cuenta con cero bloques
  if (!is.null(om)) {
    ei <- fifelse(cb$tipo == "solo_bajante", cb$ini, as.Date(format(cb$ini - 31, "%Y-%m-01")))
    cb[, enso := fase_enso(ei, fin, om)]
  }
  cb[, `:=`(def_sequia = combos$seq[i], def_bajante = combos$baj[i])]
}), fill = TRUE)
if (!nrow(todo)) {  # todas las combinaciones vacías: tabla vacía con todas las columnas
  todo <- bloques_vacio()
  if (!is.null(om)) todo[, enso := character()]
  todo[, `:=`(def_sequia = character(), def_bajante = character())]
}
fwrite(todo[def_sequia == "principal" & def_bajante == "principal"], file.path(OUT, "BLOQUES.csv"))
fwrite(todo, file.path(OUT, "BLOQUES_SENSIBILIDADES.csv"))
# piezas por definición, para conteo.R (retirar de a una y volver a armar los bloques)
saveRDS(list(bs = setNames(lapply(names(seq_def), bs_de), names(seq_def)),
             bb = setNames(lapply(names(baj_defs), function(k) bb_de(k)[fin >= inicio_fisico]), names(baj_defs)),
             nivel = nA, inicio_fisico = inicio_fisico,
             combos = combos[, .(def_sequia = seq, def_bajante = baj)]), file.path(OUT, "piezas.rds"))

# --- correlación de las dos medidas continuas, rezagos 0..12 (nivel rezagado respecto del SPEI) ---
mA <- nA[, .(nivel = mean(nivel, na.rm = TRUE)), by = .(fecha = as.Date(format(fecha, "%Y-%m-01")))]
mA[, anom := (nivel - mean(nivel[year(fecha) %between% c(1991, 2020)], na.rm = TRUE)) /
             sd(nivel[year(fecha) %between% c(1991, 2020)], na.rm = TRUE), by = month(fecha)]
z <- merge(sp, mA[, .(fecha, anom)], by = "fecha")
cor_lag <- function(z, desde = NULL, excl = FALSE) rbindlist(lapply(0:12, function(L) {
  zz <- copy(z)[, nivel_lag := shift(anom, -L)]   # nivel L meses después del SPEI
  if (excl) zz <- zz[!(year(fecha) %between% c(2019, 2022)) & !(year(fecha + 31 * L) %between% c(2019, 2022))]
  zz <- zz[complete.cases(spei, nivel_lag)]
  data.table(rezago_meses = L, n = nrow(zz), cor = cor(zz$spei, zz$nivel_lag))
}))
fwrite(rbind(cor_lag(z)[, muestra := "completa"], cor_lag(z, excl = TRUE)[, muestra := "sin_2019_2022"]),
       file.path(OUT, "CORRELACION_REZAGOS.csv"))

cat("Clasificación escrita en", OUT, "\n")
print(todo[, .N, by = .(def_sequia, def_bajante, tipo)][order(def_sequia, def_bajante, tipo)])
