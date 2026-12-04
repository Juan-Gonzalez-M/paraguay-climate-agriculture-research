# 10R v4: validación con ventana expansiva (ESPECIFICACION_10R_v4.md).
# Uso: Rscript ventana_expansiva_v4.R <mag.csv> <spei.csv> <era5.csv> <modis.csv> <run_v3/resultados> <salida>
args <- commandArgs(TRUE); stopifnot(length(args) == 6L)
out <- args[[6]]; dir.create(out, recursive = TRUE, showWarnings = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))))
env <- new.env(); a <- c(args[1:4], file.path(out, "reproduccion_v3")); env$commandArgs <- function(trailingOnly = FALSE) a
sys.source(file.path(here, "sequia_soja_v3.R"), envir = env)   # script archivado, sin modificar
d <- env$d
arch <- utils::read.csv(file.path(args[[5]], "validacion_dejar_campania_fuera.csv"), stringsAsFactors = FALSE)
nuevo <- env$val
dif <- sapply(c("base", "v1", "v3", "ndvi"), function(k) abs(arch[[k]][arch$c == "total"] - nuevo[[k]][nuevo$c == "total"]))
utils::write.csv(data.frame(modelo = names(dif), dif_abs_rmse_total = dif), file.path(out, "reproduccion.csv"), row.names = FALSE)
if (any(dif > 1e-8)) stop("La reproducción de la validación de v3 no coincide")

mods <- list(base = character(), v1 = c("Dv1", "Wv1", "K1"), v3 = c("D", "W", "K"), ndvi = c("Dn", "Wn"))
objetivo <- sort(unique(d$c)); objetivo <- objetivo[objetivo >= 2014L]
pred <- do.call(rbind, lapply(objetivo, function(cc) {
  tr <- d[d$c < cc, ]; n_tr <- table(tr$id_geo); ok <- names(n_tr)[n_tr >= 3L]
  tr <- tr[tr$id_geo %in% ok, ]; te <- d[d$c == cc & d$id_geo %in% ok, ]
  r <- data.frame(c = cc, id_geo = te$id_geo, obs = te$ly, superficie = te$superficie, rendimiento = te$rendimiento)
  for (k in names(mods)) {
    f <- stats::lm(stats::as.formula(paste("ly ~ 0 + factor(id_geo) + factor(id_geo):c", if (length(mods[[k]])) paste("+", paste(mods[[k]], collapse = "+")))), tr)
    r[[paste0("pred_", k)]] <- stats::predict(f, te)
  }
  r
}))
utils::write.csv(pred, file.path(out, "predicciones_expansivas.csv"), row.names = FALSE)
rmse <- function(e) sqrt(mean(e^2))
fila <- function(z, lab) { o <- data.frame(c = lab, n = nrow(z))
  for (k in names(mods)) o[[paste0("rmse_", k)]] <- rmse(z$obs - z[[paste0("pred_", k)]])
  prod_obs <- sum(z$superficie * z$rendimiento) / 1000
  for (k in names(mods)) o[[paste0("err_prod_pct_", k)]] <- 100 * (sum(z$superficie * exp(z[[paste0("pred_", k)]] / 100)) / 1000 / prod_obs - 1)
  o }
val <- rbind(fila(pred, "total"), do.call(rbind, lapply(split(pred, pred$c), function(z) fila(z, as.character(z$c[1])))))
utils::write.csv(val, file.path(out, "validacion_expansiva.csv"), row.names = FALSE)
pc <- val[val$c != "total", ]
comp <- do.call(rbind, lapply(setdiff(names(mods), "base"), function(k) {
  gana <- sum(pc[[paste0("rmse_", k)]] < pc$rmse_base); n <- nrow(pc)
  data.frame(modelo = k, rmse_total = val[[paste0("rmse_", k)]][1], rmse_base = val$rmse_base[1], campanias = n, gana = gana,
             p_signos = stats::binom.test(gana, n, 0.5)$p.value,
             mejora = val[[paste0("rmse_", k)]][1] < val$rmse_base[1], robusta = val[[paste0("rmse_", k)]][1] < val$rmse_base[1] && gana >= 9L)
}))
utils::write.csv(comp, file.path(out, "comparacion_base.csv"), row.names = FALSE)
print(val, digits = 3); print(comp, digits = 3)
