# Q2 calibration simulation (SPEC v2 section 5), run BEFORE rho_M is computed.
# DGP and pass rule: validation/DEVIATIONS.md (2026-12-01 20:46, item 10).
# Run from projects/42-agri-index-insurance:  Rscript --vanilla validation/code/q2_03_simulation.R
source("validation/code/q2_common.R")
set.seed(20261201)
R_REPS <- 2000L

cal <- read.csv("validation/results/q2_calibration_summary.csv")
rho_min <- cal$rho_min
Lbr <- br_ell()                 # 4 x 24 observed BR transitions (into PAM 2002..2025)
Lpy <- mag_ell()                # 4 x 17 MAG transitions (into seasons 2008..2024)
stopifnot(all(is.finite(Lbr)), all(is.finite(Lpy)))
zbr <- Lbr / sd(as.vector(Lbr)); zpy <- Lpy / sd(as.vector(Lpy))
nT <- length(T_SEASONS)

simulate <- function(Mpos, rho) {
  Ib <- mb_index(ncol(zbr), R_REPS, nT); Ip <- mb_index(ncol(zpy), R_REPS, nT)
  out <- matrix(NA_real_, R_REPS, 3)
  for (r in seq_len(R_REPS)) {
    X <- zbr[, Ib[r, Mpos], drop = FALSE]
    Y <- rho * X + sqrt(1 - rho^2) * zpy[, Ip[r, Mpos], drop = FALSE]
    out[r, ] <- c(pooled_cor(X, Y), boot_ci(X, Y))
  }
  data.frame(rho = rho, est = out[, 1], lo = out[, 2], hi = out[, 3])
}

cals <- list(M = M_SEASONS, M_no2122 = setdiff(M_SEASONS, 2021L))
res <- list(); summ <- list()
t0 <- Sys.time()
for (nm in names(cals)) {
  Mpos <- match(cals[[nm]], T_SEASONS)
  for (rho in c(0, rho_min, 2 * rho_min)) {
    s <- simulate(Mpos, rho); s$calendar <- nm; res[[length(res) + 1]] <- s
    summ[[length(summ) + 1]] <- data.frame(calendar = nm, rho = rho,
      mean_est = mean(s$est), coverage90 = mean(s$lo <= rho & rho <= s$hi),
      above = mean(s$lo > rho), below = mean(s$hi < rho),
      above_rho_min = mean(s$lo > rho_min), below_rho_min = mean(s$hi < rho_min),
      mean_width = mean(s$hi - s$lo))
  }
}
cat("runtime:", format(Sys.time() - t0), "\n")
S <- do.call(rbind, summ)
pass_cal <- function(d) {
  at_min <- d[abs(d$rho - rho_min) < 1e-12, ]
  at_min$above >= 0.03 && at_min$above <= 0.08 && at_min$below >= 0.03 && at_min$below <= 0.08 &&
    all(d$coverage90 >= 0.85 & d$coverage90 <= 0.95)
}
S$calendar_pass <- ave(seq_len(nrow(S)), S$calendar, FUN = function(i) pass_cal(S[i, ]))
S$calendar_pass <- as.logical(S$calendar_pass)
write.csv(S, "validation/results/q2_simulation.csv", row.names = FALSE)
print(S)
cat("power P(lo > rho_min | 2 rho_min):", S$above_rho_min[S$calendar == "M" & abs(S$rho - 2 * rho_min) < 1e-12],
    "  P(hi < rho_min | 0):", S$below_rho_min[S$calendar == "M" & S$rho == 0], "\n")
