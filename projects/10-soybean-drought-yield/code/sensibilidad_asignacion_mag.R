# Re-estimation of the headline model excluding department-season yields that come from a common-factor
# transition (added 2026-11-29; not part of the original research record). Companion of
# diagnostico_asignacion_mag.R, whose output mag_asignacion.csv defines the marked transitions.
# An observation (department d, season c) is excluded when the yield transition c-1 -> c is marked and d is
# one of the departments in which that ratio was computed (column deptos); departments without a value in
# c-1 are kept. Variants: no exclusion, exclusion at threshold 0.01 (factor_comun) and at 1e-6
# (factor_comun_estricto), each without and with season fixed effects. Models: v1 December-February
# (headline of the README) and v3 November-January. Estimator unchanged from sequia_soja_v3.R (department FE
# and trends, Driscoll-Kraay by season with one lag, factor G/(G-1), critical value 1.96); *_t columns use
# Student t with G-1 degrees of freedom as a small-G sensitivity.
# Additions after the re-audit (2026-11-29; asignacion_mag_reestimacion.csv is unchanged):
# - The supplied diagnostic is validated (required columns, logical flags without missing values, one row per
#   variable and transition c_hasta = c_desde + 1, department lists consistent with the counts) and must be
#   reproduced exactly by re-running diagnostico_asignacion_mag.R on the same MAG input in a temporary folder.
# - asignacion_mag_variantes.csv: further sample sensitivities with the same estimator and layout.
#   parcial_inliers_0.01 excludes the marked yield transitions (all their departments, as umbral_0.01) and,
#   in the nearly allocated yield transitions (casi_asignada), only the departments within 1% of the median
#   (deptos_dentro_1pct_ids). superficie_0.01 excludes department-seasons from marked area transitions,
#   conjunta_0.01 those whose yield and area transitions are both marked (departments in both lists), and
#   union_0.01 those from a marked yield or area transition.
# - mag_diferencias.csv: a different estimand. The change in 100 x log yield between adjacent seasons c-1 and
#   c of the estimation panel (both present for the department) is regressed on the changes in the same
#   drought, wetness and heat regressors, with department fixed effects (department trends in levels) and
#   transition fixed effects (which absorb any growth factor common to all departments). Driscoll-Kraay by
#   transition with one lag, factor G/(G-1), critical value 1.96, and Student t with G-1 degrees of freedom.
# Usage: Rscript sensibilidad_asignacion_mag.R <mag.csv> <spei.csv> <era5.csv> <modis.csv> <v3 results> <mag_asignacion.csv> <output>
args <- commandArgs(TRUE); stopifnot(length(args) == 7L)
out <- args[[7]]; dir.create(out, recursive = TRUE, showWarnings = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))))
leer <- function(p) utils::read.csv(p, stringsAsFactors = FALSE, encoding = "UTF-8")

# Re-run v3 unchanged in a temporary folder and check it against the published panel and coefficients.
tmp <- tempfile("v3_"); env <- new.env(); a <- c(args[1:4], tmp); env$commandArgs <- function(trailingOnly = FALSE) a
utils::capture.output(sys.source(file.path(here, "sequia_soja_v3.R"), envir = env))
d <- env$d; fit <- env$fit
if (!identical(leer(file.path(args[[5]], "panel_estimacion.csv")), leer(file.path(tmp, "panel_estimacion.csv"))))
  stop("The v3 panel re-run here does not reproduce the published panel_estimacion.csv")
if (!isTRUE(all.equal(leer(file.path(args[[5]], "coeficientes.csv")), leer(file.path(tmp, "coeficientes.csv")), tolerance = 1e-10)))
  stop("The v3 coefficients re-run here differ from the published ones")
unlink(tmp, recursive = TRUE)

# Validate the supplied diagnostic and tie it to the same MAG input.
asig_all <- leer(args[[6]])
req <- c("variable", "c_desde", "c_hasta", "n_deptos", "deptos_dentro_1pct", "factor_comun", "factor_comun_estricto", "deptos",
         "deptos_dentro_1pct_ids", "casi_asignada", "factor_comun_rendimiento", "factor_comun_superficie", "factor_comun_conjunta",
         "factor_comun_union")
if (length(setdiff(req, names(asig_all)))) stop("mag_asignacion.csv lacks columns: ", paste(setdiff(req, names(asig_all)), collapse = ", "))
banderas <- req[grepl("^factor_comun|^casi_asignada", req)]
for (k in banderas) if (!is.logical(asig_all[[k]]) || anyNA(asig_all[[k]])) stop("mag_asignacion.csv: column ", k, " is not a logical flag without missing values")
if (!all(asig_all$variable %in% c("soja_rendimiento", "soja_superficie")) || !all(c("soja_rendimiento", "soja_superficie") %in% asig_all$variable))
  stop("mag_asignacion.csv: unexpected or missing variables")
if (anyDuplicated(paste(asig_all$variable, asig_all$c_hasta)) || any(asig_all$c_hasta != asig_all$c_desde + 1L))
  stop("mag_asignacion.csv: transition keys are not unique adjacent seasons")
ids <- function(x) if (is.na(x) || !nzchar(x)) character() else strsplit(x, ";", fixed = TRUE)[[1]]
for (i in seq_len(nrow(asig_all))) { dp <- ids(asig_all$deptos[i]); di <- ids(asig_all$deptos_dentro_1pct_ids[i])
  if (length(dp) != asig_all$n_deptos[i] || length(di) != asig_all$deptos_dentro_1pct[i] || !all(di %in% dp) || !all(grepl("^PY-[0-9]{2}$", dp)))
    stop("mag_asignacion.csv: department lists inconsistent with counts in row ", i + 1L) }
tmp <- tempfile("diag_"); env2 <- new.env(); a2 <- c(args[[1]], tmp); env2$commandArgs <- function(trailingOnly = FALSE) a2
utils::capture.output(sys.source(file.path(here, "diagnostico_asignacion_mag.R"), envir = env2))
if (!identical(asig_all, leer(file.path(tmp, "mag_asignacion.csv"))))
  stop("The supplied mag_asignacion.csv is not reproduced by diagnostico_asignacion_mag.R from the same MAG input")
unlink(tmp, recursive = TRUE)
asig <- asig_all[asig_all$variable == "soja_rendimiento", ]
marcadas <- function(col) { z <- asig[asig[[col]], ]
  if (!nrow(z)) return(character())
  unlist(lapply(seq_len(nrow(z)), function(i) paste(strsplit(z$deptos[i], ";", fixed = TRUE)[[1]], z$c_hasta[i]))) }
excl <- list(ninguna = character(), "umbral_0.01" = marcadas("factor_comun"), "umbral_1e-6" = marcadas("factor_comun_estricto"))
key <- paste(d$id_geo, d$c)
mods <- list(v1_dic_feb = c("Dv1", "Wv1", "K1"), v3_nov_ene = c("D", "W", "K"))
estimar <- function(excl) do.call(rbind, lapply(names(mods), function(m) do.call(rbind, lapply(names(excl), function(e) do.call(rbind, lapply(c(FALSE, TRUE), function(fe) {
  keep <- !key %in% excl[[e]]; dd <- d[keep, ]; f <- fit(dd, mods[[m]], year_fe = fe)
  se <- sqrt(diag(f$V)); q <- stats::qt(0.975, f$G - 1L)
  data.frame(modelo = m, exclusion = e, efectos_campania = if (fe) "si" else "no", obs_excluidas = sum(!keep),
             campanias_con_exclusiones = paste(sort(unique(d$c[!keep])), collapse = ";"), termino = names(f$b), coef = f$b, se = se,
             ic95_inf = f$b - 1.96 * se, ic95_sup = f$b + 1.96 * se, gl_t = f$G - 1L, ic95_inf_t = f$b - q * se, ic95_sup_t = f$b + q * se,
             n = f$n, campanias = f$G, deptos = f$deptos, row.names = NULL)
}))))))
res <- estimar(excl)
utils::write.csv(res, file.path(out, "asignacion_mag_reestimacion.csv"), row.names = FALSE)
cols <- c("modelo", "exclusion", "efectos_campania", "obs_excluidas", "coef", "ic95_inf", "ic95_sup", "ic95_inf_t", "ic95_sup_t", "n", "campanias")
print(res[res$termino %in% c("Dv1", "D"), cols], digits = 4)

# Further sample sensitivities (partial allocation; area, joint and union marks).
claves <- function(z, col = "deptos") unlist(lapply(seq_len(nrow(z)), function(i) paste(ids(z[[col]][i]), z$c_hasta[i])))
sup <- asig_all[asig_all$variable == "soja_superficie", ]
k_rend <- claves(asig[asig$factor_comun, ]); k_sup <- claves(sup[sup$factor_comun, ])
excl2 <- list("parcial_inliers_0.01" = union(k_rend, claves(asig[asig$casi_asignada, ], "deptos_dentro_1pct_ids")),
              "superficie_0.01" = k_sup, "conjunta_0.01" = intersect(k_rend, k_sup), "union_0.01" = union(k_rend, k_sup))
res2 <- estimar(excl2)
utils::write.csv(res2, file.path(out, "asignacion_mag_variantes.csv"), row.names = FALSE)
print(res2[res2$termino %in% c("Dv1", "D"), cols], digits = 4)

# Origin-season filter (added in session 10, 2026-11-29): the same marked yield transitions, but the excluded
# department-season is the origin c-1 (c_desde) instead of the destination c. Same estimator and layout.
claves_origen <- function(z) unlist(lapply(seq_len(nrow(z)), function(i) paste(ids(z$deptos[i]), z$c_desde[i])))
res_o <- estimar(list("origen_0.01" = claves_origen(asig[asig$factor_comun, ])))
utils::write.csv(res_o, file.path(out, "asignacion_mag_origen.csv"), row.names = FALSE)
print(res_o[res_o$termino %in% c("Dv1", "D"), cols], digits = 4)

# Adjacent-season differences with department and transition fixed effects (a different estimand).
d <- d[order(d$id_geo, d$c), ]
prev <- match(paste(d$id_geo, d$c - 1L), paste(d$id_geo, d$c))
regs <- unique(unlist(mods)); dif <- d[!is.na(prev), c("id_geo", "c")]
for (v in c("ly", regs)) dif[[v]] <- d[[v]][!is.na(prev)] - d[[v]][prev[!is.na(prev)]]
fit_dif <- function(dd, vars, lags = 1L) {
  Z <- cbind(stats::model.matrix(~ 0 + factor(id_geo), dd), stats::model.matrix(~ 0 + factor(c), dd)[, -1, drop = FALSE])
  res <- function(v) stats::lm.fit(Z, v)$residuals
  X <- matrix(sapply(vars, function(v) res(dd[[v]])), ncol = length(vars), dimnames = list(NULL, vars)); y <- res(dd$ly)
  A <- solve(crossprod(X)); b <- drop(A %*% crossprod(X, y)); u <- y - drop(X %*% b)
  g <- rowsum(X * u, dd$c); tt <- as.integer(rownames(g)); S <- matrix(0, length(vars), length(vars))
  for (i in seq_along(tt)) for (j in seq_along(tt)) { k <- abs(tt[i] - tt[j]); if (k <= lags) S <- S + (1 - k / (lags + 1)) * tcrossprod(g[i, ], g[j, ]) }
  G <- nrow(g); V <- A %*% S %*% A * G / (G - 1)
  list(b = b, V = V, n = nrow(dd), G = G, deptos = length(unique(dd$id_geo)))
}
tabla_dif <- function(dif) do.call(rbind, lapply(names(mods), function(m) { f <- fit_dif(dif, mods[[m]]); se <- sqrt(diag(f$V)); q <- stats::qt(0.975, f$G - 1L)
  data.frame(modelo = m, estimando = "diferencia_100log_rendimiento", efectos = "departamento+transicion", termino = paste0("d_", names(f$b)),
             coef = f$b, se = se, ic95_inf = f$b - 1.96 * se, ic95_sup = f$b + 1.96 * se, gl_t = f$G - 1L, ic95_inf_t = f$b - q * se,
             ic95_sup_t = f$b + q * se, n_pares = f$n, transiciones = f$G, deptos = f$deptos,
             transicion_desde = paste0(min(dif$c) - 1L, "/", substr(min(dif$c), 3, 4)), transicion_hasta = paste0(max(dif$c), "/", substr(max(dif$c) + 1L, 3, 4)), row.names = NULL) }))
res3 <- tabla_dif(dif)
utils::write.csv(res3, file.path(out, "mag_diferencias.csv"), row.names = FALSE)
print(res3[, c("modelo", "termino", "coef", "ic95_inf", "ic95_sup", "ic95_inf_t", "ic95_sup_t", "n_pares", "transiciones")], digits = 4)

# Differences without the marked pairs (added in session 10, 2026-11-29; mag_diferencias.csv is unchanged): a pair
# c-1 -> c is dropped when its destination department-season is excluded in levels at threshold 0.01
# (umbral_0.01), and additionally when it belongs to a nearly allocated yield transition (casi_asignada, all the
# departments of that ratio). Same estimator; excluding pairs changes the residualisation, so no direction of
# change is implied.
kd <- paste(dif$id_geo, dif$c); k_casi <- claves(asig[asig$casi_asignada, ])
excl_dif <- list("umbral_0.01" = excl[["umbral_0.01"]], "umbral_0.01+casi_asignada" = union(excl[["umbral_0.01"]], k_casi))
res4 <- do.call(rbind, lapply(names(excl_dif), function(e) { keep <- !kd %in% excl_dif[[e]]
  cbind(exclusion = e, pares_excluidos = sum(!keep), tabla_dif(dif[keep, ])) }))
utils::write.csv(res4, file.path(out, "mag_diferencias_exclusion.csv"), row.names = FALSE)
print(res4[, c("exclusion", "modelo", "termino", "coef", "ic95_inf", "ic95_sup", "ic95_inf_t", "ic95_sup_t", "n_pares", "transiciones")], digits = 4)
