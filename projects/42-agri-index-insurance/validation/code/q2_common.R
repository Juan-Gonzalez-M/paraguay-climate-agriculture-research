# Shared helpers for Q2 (sourced by q2_03_simulation.R and q2_04_estimate.R).

M_SEASONS <- c(2008L, 2009L, 2014L, 2019L, 2021L, 2024L)   # MAG fecha year (season s/s+1)
T_SEASONS <- 2008:2024                                      # arrival seasons of MAG transitions
STUDY <- c("PY-01", "PY-13", "PY-14", "PY-10")
B_BOOT <- 499L

# l matrix (units x transitions): 100*dlog minus the cross-unit mean of each transition.
ell_mat <- function(W) {
  D <- 100 * (log(W[, -1, drop = FALSE]) - log(W[, -ncol(W), drop = FALSE]))
  sweep(D, 2, colMeans(D, na.rm = TRUE))
}

# MAG l over the 4 study departments; columns = arrival season (fecha year).
mag_ell <- function() {
  d <- read.csv("data/derived/mag_soy_department.csv", colClasses = "character")
  d <- d[d$variable == "soja_rendimiento" & d$id_geo %in% STUDY, ]
  d$season <- as.integer(substr(d$fecha, 1, 4)); d$x <- suppressWarnings(as.numeric(d$valor))
  W <- tapply(d$x, list(d$id_geo, d$season), identity)[STUDY, ]
  ell_mat(W)
}

# BR set l over the 4 study sets; columns = arrival season (PAM year - 1).
br_ell <- function(col = "yield_harv") {
  sy <- read.csv("validation/results/q2_set_yields.csv")
  W <- tapply(sy[[col]], list(sy$set, sy$pam_year), identity)[STUDY, ]
  L <- ell_mat(W); colnames(L) <- as.integer(colnames(L)) - 1L
  L
}

# Moving-block (length 2) index draws over n ordered positions, B draws, each of length n.
mb_index <- function(n, B, len = n) {
  starts <- seq_len(max(1, n - 1)); k <- ceiling(len / 2)
  S <- matrix(sample(starts, B * k, replace = TRUE), B, k)
  I <- do.call(cbind, lapply(seq_len(k), function(i) cbind(S[, i], pmin(S[, i] + 1, n))))
  I[, seq_len(len), drop = FALSE]
}

# Pooled correlation of X and Y (units x transitions), with a block-bootstrap 90% interval.
pooled_cor <- function(X, Y) { ok <- is.finite(X) & is.finite(Y); cor(X[ok], Y[ok]) }
boot_ci <- function(X, Y, B = B_BOOT) {
  ok <- is.finite(X) & is.finite(Y); X[!ok] <- 0; Y[!ok] <- 0
  st <- rbind(colSums(ok), colSums(X), colSums(Y), colSums(X * X), colSums(Y * Y), colSums(X * Y))
  I <- mb_index(ncol(X), B)
  nT <- ncol(X)
  C <- matrix(tabulate(as.vector((I - 1L) * B + seq_len(B)), B * nT), B, nT)   # B x T counts
  S <- C %*% t(st)                                         # B x 6 sums
  n <- S[, 1]
  r <- (S[, 6] - S[, 2] * S[, 3] / n) /
       sqrt((S[, 4] - S[, 2]^2 / n) * (S[, 5] - S[, 3]^2 / n))
  unname(quantile(r, c(0.05, 0.95), na.rm = TRUE))
}
