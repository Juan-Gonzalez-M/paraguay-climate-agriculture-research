# funciones.R — clasificación de sequías, bajantes y bloques
# Reglas: docs/es/DEFINICIONES.md, §2–§4 y el agregado de implementación del 16/12/2026.
# Solo data.table y base R. Nada se estima: cuenta y clasifica series físicas.

suppressMessages(library(data.table))

# ---------- utilidades ----------
doy365 <- function(d) {
  # día del año 1..365; el 29/2 se trata como el 28/2
  d <- as.Date(d)
  y <- as.integer(format(d, "%Y")); j <- as.integer(format(d, "%j"))
  leap <- (y %% 4 == 0 & y %% 100 != 0) | y %% 400 == 0
  j - as.integer(leap & j >= 60)
}

runs_of <- function(x) {
  # rachas de TRUE en un vector lógico (NA cuenta como FALSE): data.table(ini, fin) en índices
  x[is.na(x)] <- FALSE
  r <- rle(x); fin <- cumsum(r$lengths); ini <- fin - r$lengths + 1
  data.table(ini = ini[r$values], fin = fin[r$values])
}

# ---------- sequía (§2) ----------
pesos_soja <- function(area, deptos = c("PY-10", "PY-07", "PY-14", "PY-05"),
                       campanias = c("2007/08", "2008/09", "2009/10", "2010/11", "2011/12")) {
  a <- area[variable == "soja_superficie" & id_geo %in% deptos]
  a[, camp := sub("\\*+$", "", periodo_publicado)]
  a <- a[camp %in% campanias]
  stopifnot(nrow(a) == length(deptos) * length(campanias))
  w <- a[, .(area_media = mean(valor)), by = id_geo]
  w[, peso := area_media / sum(area_media)][]
}

spei_ponderado <- function(spei, pesos) {
  s <- merge(spei[variable == "spei_3", .(fecha = as.Date(fecha), id_geo, valor)],
             pesos[, .(id_geo, peso)], by = "id_geo")
  s[, .(spei = sum(valor * peso), n = .N), by = fecha][n == nrow(pesos)][order(fecha), .(fecha, spei)]
}

sequia_campanias <- function(sp, umbral = -1.5, meses = 2L) {
  # sp: data.table(fecha, spei) mensual. Campaña t = sep t-1..ago t; se mira febrero de t (o la media ene–feb).
  x <- copy(sp)[, `:=`(y = as.integer(format(fecha, "%Y")), m = as.integer(format(fecha, "%m")))]
  x <- x[m %in% meses]
  out <- x[, .(spei_ind = mean(spei), n = .N), by = .(campania = y)][n == length(meses)]
  out[, seca := spei_ind <= umbral][, n := NULL][order(campania)]
}

bloques_sequia <- function(sc) {
  # une campañas secas consecutivas; fecha = 1 de febrero de cada campaña
  s <- sc[seca == TRUE][order(campania)]
  if (!nrow(s)) return(data.table(tipo = character(), ini = as.Date(character()), fin = as.Date(character()),
                                  campanias = character(), spei_min = numeric()))
  s[, g := cumsum(c(1L, diff(campania) != 1L))]
  s[, .(tipo = "sequia", ini = as.Date(sprintf("%d-02-01", min(campania))),
        fin = as.Date(sprintf("%d-02-01", max(campania))),
        campanias = paste(campania, collapse = ";"), spei_min = min(spei_ind)), by = g][, g := NULL][]
}

# ---------- río: preparación y percentiles (§3) ----------
preparar_nivel <- function(niv, max_interp = 5L) {
  # niv: data.table(fecha, nivel). Duplicados se promedian; huecos <= max_interp días se interpolan.
  n <- niv[, .(nivel = mean(nivel, na.rm = TRUE)), by = .(fecha = as.Date(fecha))][order(fecha)]
  n[is.nan(nivel), nivel := NA_real_]
  full <- data.table(fecha = seq(min(n$fecha), max(n$fecha), by = "day"))
  n <- merge(full, n, by = "fecha", all.x = TRUE)
  na <- runs_of(is.na(n$nivel))
  n[, interpolado := FALSE]
  for (k in seq_len(nrow(na))) {
    i0 <- na$ini[k]; i1 <- na$fin[k]; len <- i1 - i0 + 1
    if (len <= max_interp && i0 > 1 && i1 < nrow(n)) {
      a <- n$nivel[i0 - 1]; b <- n$nivel[i1 + 1]
      set(n, i0:i1, "nivel", a + (b - a) * seq_len(len) / (len + 1))
      set(n, i0:i1, "interpolado", TRUE)
    }
  }
  n[, doy := doy365(fecha)][]
}

percentil_estacional <- function(n, p = 0.10, ref = c(1991, 2020), ventana = 15L) {
  r <- n[!is.na(nivel) & as.integer(format(fecha, "%Y")) %between% ref]
  sapply(1:365, function(d) {
    dist <- abs(r$doy - d); dist <- pmin(dist, 365L - dist)
    as.numeric(quantile(r$nivel[dist <= ventana], p, type = 7, names = FALSE))
  })
}

# ---------- bajantes ----------
tramos_bajo <- function(n, umbral365, gap_union = 60L) {
  # tramos = rachas bajo el umbral (cualquier mes), unidas si las separan < gap_union días
  b <- n$nivel < umbral365[n$doy]
  r <- runs_of(b)
  if (!nrow(r)) return(r[, grupo := integer()])
  r[, gap := ini - shift(fin) - 1L]
  r[, grupo := cumsum(is.na(gap) | gap >= gap_union)][, gap := NULL][]
}

califica_tramos <- function(n, umbral365, regla = c("principal", "a60", "anual", "ene_ago", "sep_ene"),
                            min_dias = 30L, gap_union = 60L) {
  regla <- match.arg(regla)
  r <- tramos_bajo(n, umbral365, gap_union)
  if (!nrow(r)) return(tramos_vacio())
  bajo <- n$nivel < umbral365[n$doy]; bajo[is.na(bajo)] <- FALSE
  m <- as.integer(format(n$fecha, "%m")); y <- as.integer(format(n$fecha, "%Y"))
  meses <- switch(regla, principal = 2:8, a60 = 3:8, anual = 1:12, ene_ago = 1:8, sep_ene = c(9:12, 1L))
  if (regla == "a60") {
    # agregado del 21/12/2026: 60 días por año de mar–ago sobre toda la serie;
    # los tramos que aportan días a un año que califica se unen en una sola bajante
    gdia <- rep(NA_integer_, nrow(n)); for (k in seq_len(nrow(r))) gdia[r$ini[k]:r$fin[k]] <- r$grupo[k]
    sel <- bajo & m %in% meses
    tt <- table(y[sel]); ys <- as.integer(names(tt)[tt >= 60L])
    for (Y in ys) { gs <- unique(gdia[sel & y == Y]); r[grupo %in% gs, grupo := min(gs)]
                    gdia[gdia %in% gs] <- min(gs) }
  }
  res <- r[, {
    idx <- min(ini):max(fin)   # calendario completo del tramo unido: los días intermedios cortan las rachas
    # rachas consecutivas dentro de la ventana (la ventana se corta en los meses fuera)
    en_v <- m[idx] %in% meses
    # para sep_ene la "temporada" cruza el año: año de temporada = año de enero
    temp <- if (regla == "sep_ene") y[idx] + (m[idx] >= 9L) else y[idx]
    rr <- runs_of(bajo[idx] & en_v)
    # cortar rachas que cambian de temporada
    ok <- FALSE; q_ini <- NA_real_; q_fin <- NA_real_
    if (regla == "a60") {
      tt <- table(temp[bajo[idx] & en_v]); ok <- any(tt >= 60L)
      if (ok) { ys <- as.integer(names(tt)[tt >= 60L]); s <- idx[bajo[idx] & en_v & temp %in% ys]
                q_ini <- as.numeric(n$fecha[min(s)]); q_fin <- as.numeric(n$fecha[max(s)]) }
    } else if (nrow(rr)) {
      rr <- rr[, .(i = idx[ini:fin]), by = .(k = seq_len(nrow(rr)))]
      rr[, tm := temp[match(i, idx)]]
      rr <- rr[, .(ini = min(i), fin = max(i), len = .N), by = .(k, tm)]
      q <- rr[len >= min_dias]
      ok <- nrow(q) > 0
      if (ok) { q_ini <- as.numeric(n$fecha[min(q$ini)]); q_fin <- as.numeric(n$fecha[max(q$fin)]) }
    }
    .(ini = as.numeric(n$fecha[min(idx)]), fin = as.numeric(n$fecha[max(idx)]), califica = ok,
      q_ini = q_ini, q_fin = q_fin,
      dias_bajo = sum(bajo[idx]), nivel_min = min(n$nivel[idx], na.rm = TRUE),
      deficit_md = sum(pmax(umbral365[n$doy[idx]] - n$nivel[idx], 0), na.rm = TRUE))
  }, by = grupo]
  for (v in c("ini", "fin", "q_ini", "q_fin")) set(res, j = v, value = as.Date(res[[v]], origin = "1970-01-01"))
  res[]
}

tramos_vacio <- function() data.table(grupo = integer(), ini = as.Date(character()), fin = as.Date(character()),
                                      califica = logical(), q_ini = as.Date(character()), q_fin = as.Date(character()),
                                      dias_bajo = integer(), nivel_min = numeric(), deficit_md = numeric())

bloques_bajante <- function(tr, fechas = c("tramo", "recortadas")) {
  fechas <- match.arg(fechas)
  if (!nrow(tr)) tr <- tramos_vacio()   # vacío con columnas
  b <- copy(tr[califica == TRUE])
  if (!nrow(b)) return(data.table(tipo = character(), ini = as.Date(character()), fin = as.Date(character()),
                                  dias_bajo = integer(), nivel_min = numeric(), deficit_md = numeric()))
  if (fechas == "recortadas") b[, `:=`(ini = q_ini, fin = q_fin)]
  b[, .(tipo = "bajante", ini, fin, dias_bajo, nivel_min, deficit_md)]
}

# ---------- bloques combinados (§4) ----------
combinar_bloques <- function(bs, bb, dist_max = 365L) {
  # bs: bloques de sequía (ini, fin); bb: bloques de bajante (ini, fin).
  # Componentes conexas: dos piezas se unen si la distancia entre intervalos es <= dist_max días.
  p <- rbindlist(list(if (nrow(bs)) bs[, .(tipo, ini, fin, campanias, spei_min)],
                      if (nrow(bb)) bb[, .(tipo, ini, fin, dias_bajo, nivel_min, deficit_md)]), fill = TRUE)
  if (!nrow(p)) return(bloques_vacio())
  for (v in c("campanias", "spei_min", "dias_bajo", "nivel_min", "deficit_md"))
    if (!v %in% names(p)) set(p, j = v, value = if (v == "campanias") NA_character_ else NA_real_)
  p <- p[order(ini)]; k <- nrow(p); comp <- seq_len(k)
  find <- function(i) { while (comp[i] != i) i <- comp[i]; i }
  for (i in seq_len(k)) for (j in seq_len(k)) if (i < j) {
    d <- max(as.integer(p$ini[j] - p$fin[i]), as.integer(p$ini[i] - p$fin[j]), 0L)
    if (d <= dist_max && p$tipo[i] != p$tipo[j]) { a <- find(i); b <- find(j); comp[max(a, b)] <- min(a, b) }
  }
  p[, bloque := sapply(seq_len(k), find)]
  out <- p[, .(tipo = if (uniqueN(tipo) == 2) "mixto" else if (tipo[1] == "sequia") "solo_sequia" else "solo_bajante",
               ini = min(ini), fin = max(fin),
               duracion_dias = as.integer(max(fin) - min(ini)) + 1L,
               campanias_secas = paste(na.omit(campanias), collapse = ";"),
               spei_min = suppressWarnings(min(spei_min, na.rm = TRUE)),
               nivel_min = suppressWarnings(min(nivel_min, na.rm = TRUE)),
               dias_bajo = sum(dias_bajo, na.rm = TRUE),
               deficit_md = sum(deficit_md, na.rm = TRUE),
               n_piezas = .N), by = bloque]
  out[is.infinite(spei_min), spei_min := NA][is.infinite(nivel_min), nivel_min := NA]
  out[, toca_2019_2022 := ini <= as.Date("2022-12-31") & fin >= as.Date("2019-01-01")][]
}

bloques_vacio <- function() data.table(bloque = integer(), tipo = character(), ini = as.Date(character()),
  fin = as.Date(character()), duracion_dias = integer(), campanias_secas = character(), spei_min = numeric(),
  nivel_min = numeric(), dias_bajo = numeric(), deficit_md = numeric(), n_piezas = integer(), toca_2019_2022 = logical())

# ---------- ENSO ----------
oni_mensual <- function(oni_wide) {
  # ONI trimestral centrado: DJF -> enero, JFM -> febrero, ..., NDJ -> diciembre
  l <- melt(oni_wide, id.vars = "year", variable.name = "s", value.name = "oni")
  l[, m := match(s, c("DJF","JFM","FMA","MAM","AMJ","MJJ","JJA","JAS","ASO","SON","OND","NDJ"))]
  l[!is.na(oni), .(fecha = as.Date(sprintf("%d-%02d-01", year, m)), oni)][order(fecha)]
}

fase_enso <- function(ini, fin, om) {
  mapply(function(a, b) {
    a1 <- as.Date(format(a, "%Y-%m-01")); v <- om[fecha >= a1 & fecha <= b, oni]
    if (!length(v)) return(NA_character_)
    x <- mean(v); if (x >= 0.5) "nino" else if (x <= -0.5) "nina" else "neutro"
  }, ini, fin)
}
