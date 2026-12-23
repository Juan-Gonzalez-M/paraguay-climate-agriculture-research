# 10R v3 (ventana nov-ene según calendario USDA): sequía y calor en el período crítico y rendimiento de la soja (ESPECIFICACION_10R_v3.md).
# Uso: Rscript sequia_soja_v3.R <mag.csv> <spei.csv> <era5.csv> <modis.csv> <salida>
args <- commandArgs(TRUE); stopifnot(length(args) == 5L)
out <- args[[5]]; dir.create(out, recursive = TRUE, showWarnings = FALSE)
leer <- function(p) utils::read.csv(p, stringsAsFactors = FALSE, encoding = "UTF-8")

mag <- leer(args[[1]]); mag <- mag[mag$nivel_geo == "departamento" & mag$variable %in% c("soja_rendimiento", "soja_superficie"), ]
mag$c <- as.integer(substr(mag$fecha, 1, 4))  # campaña c/c+1; cosecha de la zafra en c+1
# Dos libros MAG se solapan en 2020/21-2024/25. Solo se colapsan copias con el mismo valor.
clave <- paste(mag$id_geo, mag$c, mag$variable)
distintos <- tapply(mag$valor, clave, function(v) length(unique(round(v, 6))))
if (any(distintos > 1L)) stop("Libros MAG con valores distintos para la misma clave: ", paste(names(distintos)[distintos > 1L], collapse = "; "))
duplicados_identicos <- sum(duplicated(clave))
mag <- mag[!duplicated(clave), ]
w <- stats::reshape(mag[, c("id_geo", "c", "variable", "valor")], idvar = c("id_geo", "c"), timevar = "variable", direction = "wide")
names(w) <- sub("valor\\.soja_", "", names(w))
contab <- data.frame(paso = c("duplicados_identicos_colapsados", "filas_depto_campania", "superficie_positiva", "superficie_pos_rend_cero"),
  n = c(duplicados_identicos, nrow(w), sum(w$superficie > 0, na.rm = TRUE), sum(w$superficie > 0 & w$rendimiento == 0, na.rm = TRUE)))
w <- w[order(w$id_geo, w$c), ]
w$sup_prev <- stats::ave(w$superficie, w$id_geo, FUN = function(v) c(NA, head(v, -1)))
d <- w[!is.na(w$superficie) & w$superficie > 0 & !is.na(w$rendimiento) & w$rendimiento > 0, ]

sp <- leer(args[[2]]); sp <- sp[sp$nivel_geo == "departamento", ]
spei <- function(var, mes) { x <- sp[sp$variable == var & substr(sp$fecha, 6, 7) == mes, ]
  stats::setNames(x$valor, paste(x$id_geo, as.integer(substr(x$fecha, 1, 4)) - 1L)) }
s3ene <- spei("spei_3", "01"); s3feb <- spei("spei_3", "02"); s3abr <- spei("spei_3", "04")
# Ventana nov(c), dic(c), ene(c+1): campaña c. Devuelve suma o media por departamento-campaña (NA si faltan meses).
ventana <- function(x, meses_c, meses_c1, fun) {
  x$y <- as.integer(substr(x$fecha, 1, 4)); x$m <- as.integer(substr(x$fecha, 6, 7))
  x$c <- ifelse(x$m %in% meses_c, x$y, ifelse(x$m %in% meses_c1, x$y - 1L, NA)); x <- x[!is.na(x$c), ]
  k <- length(meses_c) + length(meses_c1)
  a <- stats::aggregate(valor ~ id_geo + c, x, function(v) if (length(v) == k) fun(v) else NA, na.action = na.pass)
  a
}
e5 <- leer(args[[3]]); e5 <- e5[e5$nivel_geo == "departamento", ]
Kv3 <- ventana(e5[e5$variable == "dias_tmax_ge_35C", ], c(11L, 12L), 1L, sum)
Kv1 <- ventana(e5[e5$variable == "dias_tmax_ge_35C", ], 12L, c(1L, 2L), sum)
hs <- e5[e5$variable %in% c("humedad_suelo_7_28cm", "humedad_suelo_28_100cm"), ]
hs <- stats::aggregate(valor ~ id_geo + fecha, hs, function(v) if (length(v) == 2L) mean(v) else NA, na.action = na.pass)
SM <- ventana(hs, c(11L, 12L), 1L, mean)
estandarizar <- function(a, desde, hasta) {
  ref <- a[a$c >= desde & a$c <= hasta, ]
  mu <- tapply(ref$valor, ref$id_geo, mean); sdv <- tapply(ref$valor, ref$id_geo, stats::sd)
  stats::setNames((a$valor - mu[a$id_geo]) / sdv[a$id_geo], paste(a$id_geo, a$c))
}
zSM <- estandarizar(SM, 1990L, 2019L)  # campañas 1990/91-2019/20 (ventanas nov 1990 - ene 2020)
mo <- leer(args[[4]]); mo <- mo[mo$nivel_geo == "departamento" & mo$variable == "modis_ndvi", ]
zND <- estandarizar(ventana(mo, c(11L, 12L), 1L, mean), 2000L, 2019L)
aK <- function(a) stats::setNames(a$valor, paste(a$id_geo, a$c))
K3 <- aK(Kv3); K1 <- aK(Kv1)
key <- paste(d$id_geo, d$c)
d$spei_ene <- unname(s3ene[key]); d$spei_feb <- unname(s3feb[key]); d$spei_abr <- unname(s3abr[key])
d$K <- unname(K3[key]); d$K1 <- unname(K1[key]); d$zsm <- unname(zSM[key]); d$zndvi <- unname(zND[key])
d$D <- pmin(d$spei_ene, 0); d$W <- pmax(d$spei_ene, 0)
d$Dv1 <- pmin(d$spei_feb, 0); d$Wv1 <- pmax(d$spei_feb, 0)
d$Dz <- pmin(d$spei_abr, 0)
d$Ds <- pmin(d$zsm, 0); d$Ws <- pmax(d$zsm, 0)
d$Dn <- pmin(d$zndvi, 0); d$Wn <- pmax(d$zndvi, 0)
d$ly <- 100 * log(d$rendimiento)
necesarias <- c("spei_ene", "spei_feb", "spei_abr", "K", "K1", "zsm", "zndvi")
contab <- rbind(contab, data.frame(paso = c("muestra_positiva", "sin_clima_o_ndvi"), n = c(nrow(d), sum(!stats::complete.cases(d[, necesarias])))))
d <- d[stats::complete.cases(d[, necesarias]), ]
utils::write.csv(data.frame(campanias = paste(range(d$c), collapse = "-"), n = nrow(d)), file.path(out, "muestra.csv"), row.names = FALSE)

# Estimación: FE + tendencia por departamento (within vía residualización), DK por campaña.
fit <- function(d, vars, weights = NULL, year_fe = FALSE, lags = 1L) {
  Z <- stats::model.matrix(~ 0 + factor(id_geo) + factor(id_geo):c, d)
  if (year_fe) Z <- cbind(Z, stats::model.matrix(~ 0 + factor(c), d)[, -1, drop = FALSE])
  wts <- if (is.null(weights)) rep(1, nrow(d)) else weights
  sw <- sqrt(wts); res <- function(v) stats::lm.fit(Z * sw, v * sw)$residuals
  X <- sapply(vars, function(v) res(d[[v]])); y <- res(d$ly)
  X <- matrix(X, ncol = length(vars), dimnames = list(NULL, vars))
  A <- solve(crossprod(X)); b <- drop(A %*% crossprod(X, y)); u <- y - drop(X %*% b)
  g <- rowsum(X * u, d$c); tt <- as.integer(rownames(g)); S <- matrix(0, length(vars), length(vars))
  for (i in seq_along(tt)) for (j in seq_along(tt)) { k <- abs(tt[i] - tt[j]); if (k <= lags) S <- S + (1 - k / (lags + 1)) * tcrossprod(g[i, ], g[j, ]) }
  G <- nrow(g); V <- A %*% S %*% A * G / (G - 1)
  list(b = b, V = V, n = nrow(d), G = G, deptos = length(unique(d$id_geo)))
}
tabla <- function(f, esp) data.frame(especificacion = esp, termino = names(f$b), coef = f$b, se = sqrt(diag(f$V)),
  ic95_inf = f$b - 1.96 * sqrt(diag(f$V)), ic95_sup = f$b + 1.96 * sqrt(diag(f$V)), n = f$n, campanias = f$G, deptos = f$deptos, row.names = NULL)
v <- c("D", "W", "K")
m0 <- fit(d, v)
est <- rbind(tabla(m0, "principal_nov_ene"),
  tabla(fit(d, c("Ds", "Ws", "K")), "S1_humedad_suelo"),
  tabla(fit(d, c("D", "W", "K", "Dz")), "S2_zafrinia_abril"),
  tabla(fit(d, c("Dv1", "Wv1", "K1")), "S3_ventana_v1_dic_feb"),
  tabla(fit(d[d$c != 2021L, ], v), "R4_sin_2021_22"),
  tabla(fit(d, c("Dn", "Wn")), "NDVI_referencia"))
utils::write.csv(est, file.path(out, "coeficientes.csv"), row.names = FALSE)

pred_loo <- function(vars) {
  do.call(rbind, lapply(sort(unique(d$c)), function(cc) {
    tr <- d[d$c != cc, ]; te <- d[d$c == cc & d$id_geo %in% tr$id_geo, ]
    f <- stats::lm(stats::as.formula(paste("ly ~ 0 + factor(id_geo) + factor(id_geo):c", if (length(vars)) paste("+", paste(vars, collapse = "+")))), tr)
    data.frame(c = cc, id_geo = te$id_geo, obs = te$ly, pred = stats::predict(f, te))
  }))
}
mods <- list(base = character(), v1 = c("Dv1", "Wv1", "K1"), v3 = v, S1 = c("Ds", "Ws", "K"), S2 = c(v, "Dz"), ndvi = c("Dn", "Wn"))
pr <- lapply(mods, pred_loo)
ev <- pr$base[, c("c", "id_geo", "obs")]
for (k in names(pr)) ev[[paste0("e_", k)]] <- ev$obs - pr[[k]]$pred
rmse <- function(e) sqrt(mean(e^2))
fila <- function(z, lab) data.frame(c = lab, n = nrow(z), as.list(sapply(names(mods), function(k) rmse(z[[paste0("e_", k)]]))))
val <- rbind(fila(ev, "total"), do.call(rbind, lapply(split(ev, ev$c), function(z) fila(z, as.character(z$c[1])))))
utils::write.csv(val, file.path(out, "validacion_dejar_campania_fuera.csv"), row.names = FALSE)

# Regla de decisión fijada
mod <- val[val$c %in% c("2012", "2013"), ]
usa_v3 <- val$v3[1] < val$v1[1] && any(mod$v3 < mod$v1)
dec <- data.frame(rmse_v1 = val$v1[1], rmse_v3 = val$v3[1], mejora_moderado = any(mod$v3 < mod$v1), principal = if (usa_v3) "v3" else "v1")
utils::write.csv(dec, file.path(out, "decision.csv"), row.names = FALSE)
print(dec)

# Pérdida implícita con el modelo principal resultante
if (usa_v3) { vv <- v; mm <- m0; KK <- "K" } else { vv <- c("Dv1", "Wv1", "K1"); mm <- fit(d, vv); KK <- "K1" }
d$Kbar <- stats::ave(d[[KK]], d$id_geo)
perdida <- function(b) { eff <- b[[vv[1]]] * d[[vv[1]]] + b[[vv[2]]] * d[[vv[2]]] + b[[vv[3]]] * (d[[KK]] - d$Kbar)
  tapply(d$superficie * d$rendimiento / 1000 * (exp(-eff / 100) - 1), d$c, sum) }
p0 <- perdida(mm$b)
J <- sapply(vv, function(k) { h <- 1e-6; bb <- mm$b; bb[[k]] <- bb[[k]] + h; (perdida(bb) - p0) / h })
se_p <- sqrt(rowSums((J %*% mm$V) * J))
prod <- tapply(d$superficie * d$rendimiento / 1000, d$c, sum)
perd <- data.frame(campania = paste0(names(p0), "/", substr(as.integer(names(p0)) + 1L, 3, 4)), modelo = dec$principal, produccion_t = as.numeric(prod),
                   perdida_t = as.numeric(p0), ic95_inf = as.numeric(p0 - 1.96 * se_p), ic95_sup = as.numeric(p0 + 1.96 * se_p),
                   perdida_pct_produccion = 100 * as.numeric(p0 / prod))
utils::write.csv(perd, file.path(out, "perdida_implicita_por_campania.csv"), row.names = FALSE)
utils::write.csv(d[, c("id_geo", "c", "superficie", "rendimiento", "spei_ene", "spei_feb", "spei_abr", "K", "K1", "zsm", "zndvi")], file.path(out, "panel_estimacion.csv"), row.names = FALSE)
utils::write.csv(contab, file.path(out, "contabilidad.csv"), row.names = FALSE)
grDevices::png(file.path(out, "validacion_por_campania.png"), width = 1600, height = 800, res = 150)
M <- t(as.matrix(val[-1, c("base", "v1", "v3", "S1", "ndvi")]))
graphics::barplot(M, beside = TRUE, names.arg = val$c[-1], las = 2, legend.text = c("sin clima", "v1 dic-feb", "v3 nov-ene", "S1 humedad suelo", "NDVI"),
  args.legend = list(x = "topleft", bty = "n", cex = 0.8), ylab = "RMSE (100 × log rend.)", main = "Validación dejando una campaña fuera")
grDevices::dev.off()
cat("muestra:", nrow(d), "\n")
