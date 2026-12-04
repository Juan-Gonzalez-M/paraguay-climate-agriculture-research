# 10R sensitivities added for the public release (2026-11-29). Not part of the original research record.
# 1. Pooled fit vs season fixed effects, December-February (v1) and November-January (v3).
# 2. Season deletion (v1): drop each season in turn, and the three drought episodes of the v1 record
#    (2008/09, 2011/12, 2021/22) jointly.
# 2b. Robustness checks R1, R2 and R4 of the v1 report (R3 needs an undistributed series).
# 3. Two objectives of the v4 comparison: per-season share of the net reduction in squared errors,
#    and production error of the evaluated departments (median absolute error, coverage).
# Inference: the v3 estimator unchanged (department FE and trends, Driscoll-Kraay by season, one lag,
# factor G/(G-1), normal critical value 1.96). Columns *_t use the Student t critical value with G-1
# degrees of freedom, reported only as a small-G sensitivity.
# Usage: Rscript sensibilidad_campania.R <mag.csv> <spei.csv> <era5.csv> <modis.csv> <v3 results> <v4 results> <output>
args <- commandArgs(TRUE); stopifnot(length(args) == 7L)
out <- args[[7]]; dir.create(out, recursive = TRUE, showWarnings = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))))
leer <- function(p) utils::read.csv(p, stringsAsFactors = FALSE, encoding = "UTF-8")

# Re-run v3 unchanged in a temporary folder to obtain its panel and estimator, and check that it
# reproduces the published panel and coefficients.
tmp <- tempfile("v3_"); env <- new.env(); a <- c(args[1:4], tmp); env$commandArgs <- function(trailingOnly = FALSE) a
utils::capture.output(sys.source(file.path(here, "sequia_soja_v3.R"), envir = env))
d <- env$d; fit <- env$fit
cols <- c("id_geo", "c", "superficie", "rendimiento", "spei_ene", "spei_feb", "spei_abr", "K", "K1", "zsm", "zndvi")
pub <- leer(file.path(args[[5]], "panel_estimacion.csv"))
nueva <- leer(file.path(tmp, "panel_estimacion.csv"))
if (!identical(pub, nueva) || nrow(pub) != nrow(d) || !all(pub$id_geo == d$id_geo & pub$c == d$c))
  stop("The v3 panel re-run here does not reproduce the published panel_estimacion.csv")
cpub <- leer(file.path(args[[5]], "coeficientes.csv")); cnew <- leer(file.path(tmp, "coeficientes.csv"))
if (!isTRUE(all.equal(cpub, cnew, tolerance = 1e-10))) stop("The v3 coefficients re-run here differ from the published ones")
unlink(tmp, recursive = TRUE)

tabla <- function(f, modelo, efectos, excluidas) {
  se <- sqrt(diag(f$V)); q <- stats::qt(0.975, f$G - 1L)
  data.frame(modelo = modelo, efectos_campania = efectos, campanias_excluidas = excluidas, termino = names(f$b), coef = f$b, se = se,
             ic95_inf = f$b - 1.96 * se, ic95_sup = f$b + 1.96 * se, gl_t = f$G - 1L, ic95_inf_t = f$b - q * se, ic95_sup_t = f$b + q * se,
             n = f$n, campanias = f$G, deptos = f$deptos, row.names = NULL)
}
mods <- list(v1_dic_feb = c("Dv1", "Wv1", "K1"), v3_nov_ene = c("D", "W", "K"))

# 1. Pooled vs season fixed effects.
ef <- do.call(rbind, lapply(names(mods), function(m) rbind(
  tabla(fit(d, mods[[m]]), m, "no", "ninguna"),
  tabla(fit(d, mods[[m]], year_fe = TRUE), m, "si", "ninguna"))))
utils::write.csv(ef, file.path(out, "efectos_fijos_campania.csv"), row.names = FALSE)

# 2. Season deletion, v1 window, with and without season fixed effects.
etiqueta <- function(cc) paste0(cc, "/", substr(cc + 1L, 3, 4))
episodios <- c(2008L, 2011L, 2021L)
el <- do.call(rbind, lapply(c(FALSE, TRUE), function(fe) {
  efe <- if (fe) "si" else "no"
  rbind(do.call(rbind, lapply(sort(unique(d$c)), function(cc) tabla(fit(d[d$c != cc, ], mods$v1_dic_feb, year_fe = fe), "v1_dic_feb", efe, etiqueta(cc)))),
        tabla(fit(d[!d$c %in% episodios, ], mods$v1_dic_feb, year_fe = fe), "v1_dic_feb", efe, paste(etiqueta(episodios), collapse = "+")))
}))
utils::write.csv(el, file.path(out, "eliminacion_campania.csv"), row.names = FALSE)

# 2b. Robustness checks R1-R4 of the original v1 report (docs/es/RESULTADOS_10R.md), December-February.
# R1 weights by the department's area in the previous season (rows without it are dropped); R2 adds season
# fixed effects; R3 (March SPEI-6) needs a series that is not distributed and is not reconstructed;
# R4 drops 2021/22. The v1 panel itself is not distributed: these use the published v3 panel, and the
# v1 estimates are reproduced only to the extent that both panels coincide (compare with the report).
r1 <- d[!is.na(d$sup_prev), ]
rob <- rbind(tabla(fit(d, mods$v1_dic_feb), "v1_dic_feb", "no", "principal"),
             transform(tabla(fit(r1, mods$v1_dic_feb, weights = r1$sup_prev), "v1_dic_feb", "no", "ninguna"), campanias_excluidas = "R1_pondera_superficie_previa"),
             transform(tabla(fit(d, mods$v1_dic_feb, year_fe = TRUE), "v1_dic_feb", "si", "ninguna"), campanias_excluidas = "R2_efectos_fijos_campania"),
             transform(tabla(fit(d[d$c != 2021L, ], mods$v1_dic_feb), "v1_dic_feb", "no", "2021/22"), campanias_excluidas = "R4_sin_2021_22"))
names(rob)[names(rob) == "campanias_excluidas"] <- "chequeo"
utils::write.csv(rob, file.path(out, "robustez_v1.csv"), row.names = FALSE)

# 3. Two objectives of the v4 comparison, from the published predictions.
pr <- leer(file.path(args[[6]], "predicciones_expansivas.csv"))
mv4 <- c("base", "v1", "v3", "ndvi")
sse <- sapply(mv4, function(k) tapply((pr$obs - pr[[paste0("pred_", k)]])^2, pr$c, sum))
prod_obs <- tapply(pr$superficie * pr$rendimiento / 1000, pr$c, sum)
err <- sapply(mv4, function(k) 100 * (tapply(pr$superficie * exp(pr[[paste0("pred_", k)]] / 100) / 1000, pr$c, sum) / prod_obs - 1))
contrib <- do.call(rbind, lapply(setdiff(mv4, "base"), function(k) {
  red <- sse[, "base"] - sse[, k]
  data.frame(modelo = k, c = as.integer(rownames(sse)), n = as.integer(table(pr$c)), sse_base = sse[, "base"], sse_modelo = sse[, k],
             reduccion_sse = red, participacion_pct = 100 * red / sum(red), err_prod_pct_base = err[, "base"], err_prod_pct_modelo = err[, k], row.names = NULL)
}))
utils::write.csv(contrib, file.path(out, "v4_contribucion_por_campania.csv"), row.names = FALSE)
cober <- function(cc) { z <- pub[pub$c == cc, ]; e <- pr[pr$c == cc, ]
  c(deptos_panel = nrow(z), deptos_evaluados = nrow(e), cobertura_pct = 100 * sum(e$superficie * e$rendimiento) / sum(z$superficie * z$rendimiento)) }
res <- do.call(rbind, lapply(mv4, function(k) {
  sin21 <- pr$c != 2021L
  data.frame(modelo = k, rmse_total = sqrt(sum(sse[, k]) / nrow(pr)),
             rmse_sin_2021_22 = sqrt(sum((pr$obs[sin21] - pr[[paste0("pred_", k)]][sin21])^2) / sum(sin21)),
             mediana_abs_err_prod_pct = stats::median(abs(err[, k])), err_prod_pct_2021_22 = err["2021", k])
}))
cb <- cober(2021L)
res$deptos_panel_2021_22 <- cb[["deptos_panel"]]; res$deptos_evaluados_2021_22 <- cb[["deptos_evaluados"]]
res$cobertura_produccion_2021_22_pct <- cb[["cobertura_pct"]]
utils::write.csv(res, file.path(out, "v4_resumen_objetivos.csv"), row.names = FALSE)
print(ef[ef$termino %in% c("Dv1", "D"), c("modelo", "efectos_campania", "coef", "ic95_inf", "ic95_sup", "ic95_inf_t", "ic95_sup_t")], digits = 4)
print(el[el$termino == "Dv1", c("efectos_campania", "campanias_excluidas", "coef", "ic95_inf", "ic95_sup")], digits = 4)
print(rob[, c("chequeo", "termino", "coef", "ic95_inf", "ic95_sup", "n")], digits = 4)
print(contrib[contrib$modelo == "v1", c("c", "reduccion_sse", "participacion_pct", "err_prod_pct_base", "err_prod_pct_modelo")], digits = 4)
print(res, digits = 4)
