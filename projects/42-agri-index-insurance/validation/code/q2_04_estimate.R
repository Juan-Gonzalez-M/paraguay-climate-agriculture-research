# Q2 estimate (SPEC v2 section 5): rho_M between MAG department l and PAM BR-set l.
# Labels only if the calibration simulation passed (q2_simulation.csv); otherwise point
# estimates only. Run after q2_03_simulation.R, from projects/42-agri-index-insurance:
#   Rscript --vanilla validation/code/q2_04_estimate.R
source("validation/code/q2_common.R")
set.seed(20261202)
cal <- read.csv("validation/results/q2_calibration_summary.csv")
sim <- read.csv("validation/results/q2_simulation.csv")
rho_min <- cal$rho_min

Lpy <- mag_ell()
calendars <- list(M = M_SEASONS, M_no2122 = setdiff(M_SEASONS, 2021L),
                  all = T_SEASONS, all_no2122 = setdiff(T_SEASONS, c(2021L, 2022L)))
rows <- list()
for (yc in c("yield_harv", "yield_plant")) {
  Lbr <- br_ell(yc)
  for (nm in names(calendars)) {
    cc <- as.character(calendars[[nm]])
    X <- Lpy[STUDY, cc, drop = FALSE]; Y <- Lbr[STUDY, cc, drop = FALSE]
    simcal <- if (grepl("no2122", nm)) "M_no2122" else "M"
    passed <- grepl("^M", nm) && all(sim$calendar_pass[sim$calendar == simcal])
    ci <- if (passed) boot_ci(X, Y) else c(NA, NA)
    label <- if (!grepl("^M", nm)) "descriptive (all transitions)" else
      if (!passed) "descriptive only (calibration failed)" else
      if (ci[1] > rho_min) "evidence of local concordance" else
      if (ci[2] < rho_min) "concordance below the relevant minimum" else "inconclusive"
    per_dep <- sapply(STUDY, function(d) cor(X[d, ], Y[d, ]))
    rows[[length(rows) + 1]] <- data.frame(yield = yc, calendar = nm, n_transitions = length(cc),
      n_points = sum(is.finite(X) & is.finite(Y)), rho = pooled_cor(X, Y), ci90_lo = ci[1], ci90_hi = ci[2],
      rho_min = rho_min, rho_min_ext = cal$rho_min_ext, label = label,
      t(setNames(per_dep, paste0("rho_", sub("-", "", STUDY)))))
  }
}
out <- do.call(rbind, rows)
write.csv(out, "validation/results/q2_rho.csv", row.names = FALSE)
print(out, digits = 3)
# Point-level data for the record.
Lbr <- br_ell("yield_harv")
pts <- do.call(rbind, lapply(as.character(T_SEASONS), function(s) data.frame(season = s,
  department = STUDY, ell_mag = Lpy[STUDY, s], ell_pam = Lbr[STUDY, s], in_M = as.integer(s) %in% M_SEASONS)))
write.csv(pts, "validation/results/q2_ell_points.csv", row.names = FALSE)
