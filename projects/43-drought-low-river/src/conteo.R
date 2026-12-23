# conteo.R — conteo por tipo en cinco muestras, estabilidad, retiro de a uno,
# nivel del criterio de salida y variación residual del nivel (DEFINICIONES, agregado del 16/12/2026).
# Uso: Rscript src/conteo.R [--sintetico]   (desde la carpeta del proyecto). Corre bloques.R antes.
# No entra ninguna variable económica: solo series físicas.
source("src/funciones.R")
args <- commandArgs(TRUE); SINT <- "--sintetico" %in% args
OUT <- if (SINT) "salidas/sintetico" else "salidas"
if (!file.exists(file.path(OUT, "piezas.rds"))) { cat("Sin", file.path(OUT, "piezas.rds"), ": corré bloques.R primero.\n"); quit(status = 0) }
pz  <- readRDS(file.path(OUT, "piezas.rds"))
tod <- fread(file.path(OUT, "BLOQUES_SENSIBILIDADES.csv"))[, `:=`(ini = as.Date(ini), fin = as.Date(fin))]

MUESTRAS <- data.table(muestra = c("fisica", "pib", "comercio", "comercio_1994", "fiscal"),
                       desde   = as.Date(c(format(pz$inicio_fisico), "1994-01-01", "2006-01-01", "1994-01-01", "2003-01-01")))
CENT_SEQ <- c("u125", "u175", "ene_feb"); CENT_BAJ <- c("p05", "p15", "a60", "pilar")
TIPOS <- c("solo_sequia", "solo_bajante", "mixto")
toca <- function(ini, fin) ini <= as.Date("2022-12-31") & fin >= as.Date("2019-01-01")

# ---------- 1. conteo: combinación × muestra × con/sin 2019–2022 × tipo ----------
combos <- pz$combos   # listado completo, también las combinaciones sin bloques
cuenta <- function(b, desde, excl) {
  x <- b[ini >= desde]; if (excl) x <- x[toca_2019_2022 == FALSE]
  as.list(setNames(sapply(TIPOS, function(t) sum(x$tipo == t)), TIPOS))
}
conteo <- rbindlist(lapply(seq_len(nrow(combos)), function(i) {
  b <- tod[def_sequia == combos$def_sequia[i] & def_bajante == combos$def_bajante[i]]
  rbindlist(lapply(seq_len(nrow(MUESTRAS)), function(j) rbindlist(lapply(c(FALSE, TRUE), function(ex)
    data.table(def_sequia = combos$def_sequia[i], def_bajante = combos$def_bajante[i],
               muestra = MUESTRAS$muestra[j], sin_2019_2022 = ex, as.data.table(cuenta(b, MUESTRAS$desde[j], ex)))))))
}))
fwrite(conteo, file.path(OUT, "CONTEO.csv"))

# ---------- 2. estabilidad: bloques «solo» de la principal presentes en cada combinación central ----------
pr <- tod[def_sequia == "principal" & def_bajante == "principal"]
cent <- rbind(data.table(def_sequia = CENT_SEQ, def_bajante = "principal"),
              data.table(def_sequia = "principal", def_bajante = CENT_BAJ))
# lista fija de siete centrales; si falta una (p. ej. pilar), la estabilidad queda indeterminada
cent[, disponible := paste(def_sequia, def_bajante) %in% paste(combos$def_sequia, combos$def_bajante)]
estable <- function(r) {
  v <- sapply(which(cent$disponible), function(k) {
    o <- tod[def_sequia == cent$def_sequia[k] & def_bajante == cent$def_bajante[k] & tipo == r$tipo]
    any(o$ini <= r$fin & o$fin >= r$ini)
  })
  if (!all(v)) FALSE else if (all(cent$disponible)) TRUE else NA
}
pr[, estable := if (.N) sapply(seq_len(.N), function(i) if (tipo[i] == "mixto") NA else estable(pr[i])) else logical()]
fwrite(pr, file.path(OUT, "BLOQUES_PRINCIPAL_ESTABILIDAD.csv"))

# ---------- 3. retirar de a una pieza (fuera de 2019–2022) y volver a armar ----------
bs <- pz$bs$principal; bb <- pz$bb$principal
piezas <- rbind(if (nrow(bs)) bs[, .(tipo, ini, fin, i = seq_len(.N))] else NULL,
                if (nrow(bb)) bb[, .(tipo, ini, fin, i = seq_len(.N))] else NULL)
loo <- if (is.null(piezas)) data.table() else rbindlist(lapply(seq_len(nrow(piezas)), function(k) {
  p <- piezas[k]; if (toca(p$ini, p$fin)) return(NULL)
  bs2 <- if (p$tipo == "sequia") bs[-p$i] else bs; bb2 <- if (p$tipo == "bajante") bb[-p$i] else bb
  cb <- combinar_bloques(bs2, bb2)
  f <- function(desde) { x <- if (nrow(cb)) cb[toca_2019_2022 == FALSE & ini >= desde] else data.table(tipo = character())
    list(sequia = sum(x$tipo == "solo_sequia"), bajante = sum(x$tipo == "solo_bajante")) }
  a <- f(pz$inicio_fisico); d <- f(as.Date("2006-01-01"))
  data.table(retirada = paste(p$tipo, p$ini), solo_sequia = a$sequia, solo_bajante = a$bajante,
             solo_sequia_2006 = d$sequia, solo_bajante_2006 = d$bajante)
}))
fwrite(loo, file.path(OUT, "RETIRO_DE_A_UNO.csv"))

# ---------- 4. nivel del criterio de salida ----------
nivel_de <- function(cf, c06, est_s = NA, est_b = NA, est_b06 = NA, loo_s = NA, loo_b = NA, loo_b06 = NA, completo = FALSE) {
  # cf: conteo física sin 2019–2022; c06: comercio (desde 2006) sin 2019–2022.
  # completo = FALSE: «nivel por conteo» (solo conteos). completo = TRUE: exige estabilidad y retiro de a uno;
  # un control indeterminado (NA) no se da por cumplido. El residual del Nivel 2 no se evalúa acá.
  ok <- function(x) if (!completo) TRUE else !is.na(x) && x >= 3
  if (cf$solo_sequia >= 4 && cf$solo_bajante >= 4 && ok(est_s) && ok(est_b) && ok(loo_s) && ok(loo_b)) return("1")
  if (c06$solo_bajante >= 4 && ok(est_b06) && ok(loo_b06) && c06$solo_sequia >= 2) return("2")
  if (cf$solo_sequia >= 2 || cf$solo_bajante >= 2 || cf$mixto >= 2) return("3")
  "no_invertir"
}
gc <- function(s, b, m) conteo[def_sequia == s & def_bajante == b & muestra == m & sin_2019_2022 == TRUE]
gc_con <- function(s, b, m) conteo[def_sequia == s & def_bajante == b & muestra == m & sin_2019_2022 == FALSE]
fuera <- pr[toca_2019_2022 == FALSE & ini >= pz$inicio_fisico]   # misma pertenencia que el conteo
# NA (indeterminado) se propaga: si hay bloques sin evaluar, el conteo de estables queda NA
sum_est <- function(x) if (!length(x)) 0L else if (anyNA(x)) NA_integer_ else sum(x)
est_s <- fuera[tipo == "solo_sequia", sum_est(estable)]
est_b <- fuera[tipo == "solo_bajante", sum_est(estable)]
est_b06 <- fuera[tipo == "solo_bajante" & ini >= as.Date("2006-01-01"), sum_est(estable)]
mn <- function(v) if (length(v)) min(v) else NA
niveles <- rbindlist(lapply(seq_len(nrow(combos)), function(i) {
  s <- combos$def_sequia[i]; b <- combos$def_bajante[i]; P <- s == "principal" && b == "principal"
  n_conteo <- nivel_de(gc(s, b, "fisica"), gc(s, b, "comercio"))
  n_compl  <- if (P) nivel_de(gc(s, b, "fisica"), gc(s, b, "comercio"), est_s, est_b, est_b06,
                              mn(loo$solo_sequia), mn(loo$solo_bajante), mn(loo$solo_bajante_2006), completo = TRUE)
              else NA_character_
  n_con <- nivel_de(gc_con(s, b, "fisica"), gc_con(s, b, "comercio"))
  data.table(def_sequia = s, def_bajante = b, central = P || (s %in% CENT_SEQ & b == "principal") || (s == "principal" & b %in% CENT_BAJ),
             nivel_conteo_sin_2019_2022 = n_conteo, nivel_completo_sin_2019_2022 = n_compl,
             nivel_conteo_con_2019_2022 = n_con)
}))
pn <- niveles[def_sequia == "principal" & def_bajante == "principal", nivel_conteo_sin_2019_2022]
iguales <- all(niveles[central == TRUE, nivel_conteo_sin_2019_2022] == pn)
niveles[, estable_central := if (!iguales) FALSE else if (all(cent$disponible)) TRUE else NA]
fwrite(niveles, file.path(OUT, "NIVELES.csv"))

# ---------- 5. variación residual del nivel (§7): MCO entre series físicas ----------
RAIZ <- "../10-soybean-drought-yield/data/derived"
sp_d <- fread(file.path(RAIZ, "spei3_department.csv"))[variable == "spei_3", .(fecha = as.Date(fecha), id_geo, valor)]
sp_l <- fread("salidas/spei3_ponderado_mensual.csv")[, .(fecha = as.Date(fecha), local = spei)]
ch   <- sp_d[id_geo %in% c("PY-15", "PY-16"), .(chaco = mean(valor), k = .N), by = fecha][k == 2, .(fecha, chaco)]
nac  <- sp_d[id_geo == "PY-00", .(fecha, nacional = valor)]
X <- Reduce(function(a, b) merge(a, b, by = "fecha"), list(sp_l, ch, nac))[order(fecha)]
stopifnot(all(diff(as.integer(format(X$fecha, "%Y")) * 12 + as.integer(format(X$fecha, "%m"))) == 1))
for (v in c("local", "chaco", "nacional")) for (L in 0:12) X[, (sprintf("%s_l%02d", v, L)) := shift(get(v), L)]
nA <- pz$nivel
mA <- nA[, .(nivel = mean(nivel, na.rm = TRUE), dias = sum(!is.na(nivel))), by = .(fecha = as.Date(format(fecha, "%Y-%m-01")))]
mA <- mA[dias >= 20]   # un mes con menos de 20 días con dato queda fuera
mA[, m := month(fecha)]
ref <- mA[year(fecha) %between% c(1991, 2020), .(mu = mean(nivel), sdv = sd(nivel)), by = m]
mA <- merge(mA, ref, by = "m")[, anom := (nivel - mu) / sdv][, .(fecha, anom)]
Z <- merge(mA, X, by = "fecha")[year(fecha) >= 1982 & !(year(fecha) %between% c(2019, 2022))]
regs <- grep("_l[0-9]{2}$", names(Z), value = TRUE)
Z <- Z[complete.cases(Z[, c("anom", regs), with = FALSE])]
fit <- lm(reformulate(regs, "anom"), data = Z)
Z[, resid := residuals(fit)]
bl_baj <- pr[tipo %in% c("solo_bajante", "mixto") & toca_2019_2022 == FALSE]
aporte <- rbindlist(lapply(seq_len(nrow(bl_baj)), function(i) {
  r <- bl_baj[i]; inb <- Z$fecha >= as.Date(format(r$ini, "%Y-%m-01")) & Z$fecha <= r$fin
  data.table(bloque = r$bloque, tipo = r$tipo, ini = r$ini, fin = r$fin, meses = sum(inb),
             resid_medio = if (any(inb)) mean(Z$resid[inb]) else NA_real_,
             parte_scr = sum(Z$resid[inb]^2) / sum(Z$resid^2))
}))
res <- data.table(n_meses = nrow(Z), desde = min(Z$fecha), hasta = max(Z$fecha), k = length(regs),
                  r2 = summary(fit)$r.squared, r2_aj = summary(fit)$adj.r.squared, sd_resid = sd(Z$resid),
                  parte_scr_bloques = if (nrow(aporte)) sum(aporte$parte_scr) else 0)
fwrite(res, file.path(OUT, "RESIDUAL_NIVEL.csv")); fwrite(aporte, file.path(OUT, "RESIDUAL_APORTE_BLOQUES.csv"))

# ---------- resumen en pantalla ----------
cat("\nConteo, combinación principal (fuera de 2019–2022 = sin_2019_2022 TRUE):\n")
print(conteo[def_sequia == "principal" & def_bajante == "principal"])
cat("\nEstables (fuera de 2019–2022): solo_sequia", est_s, "| solo_bajante", est_b, "| solo_bajante desde 2006", est_b06, "\n")
cat("Retiro de a uno, mínimos: solo_sequia", mn(loo$solo_sequia), "| solo_bajante", mn(loo$solo_bajante), "\n")
cat("\nNiveles:\n"); print(niveles)
cat("\nVariación residual del nivel:\n"); print(res)
