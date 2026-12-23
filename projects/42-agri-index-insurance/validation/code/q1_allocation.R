# Q1 (SPEC v2, section 1): can MAG departmental area and production be reproduced,
# within rounding, as a fixed allocation of the departmental sum from a reference season?
# Base R only. Run from projects/42-agri-index-insurance:
#   Rscript --vanilla validation/code/q1_allocation.R
# Inputs: data/derived/mag_soy_department.csv. Outputs: validation/results/q1_*.csv
# Clarifications of the spec: validation/DEVIATIONS.md (2026-12-01 20:42).

d <- read.csv("data/derived/mag_soy_department.csv", colClasses = "character")
d$season <- as.integer(substr(d$fecha, 1, 4))
d$x <- suppressWarnings(as.numeric(d$valor))
d$is_dec <- grepl(".", d$valor, fixed = TRUE)
d$tau <- ifelse(d$is_dec, 1e-9, 0.5 / d$x)

wide <- function(v) {
  s <- d[d$variable == v, ]
  list(x = tapply(s$x, list(s$id_geo, s$season), identity),
       tau = tapply(s$tau, list(s$id_geo, s$season), identity))
}
A <- wide("soja_superficie"); Y <- wide("soja_rendimiento")
deps <- rownames(A$x); seasons <- sort(unique(d$season))
Y$x <- Y$x[deps, ]; Y$tau <- Y$tau[deps, ]
Q <- list(x = Y$x * A$x / 1000, tau = Y$tau + A$tau)
vars <- list(A = A, Q = Q)
lab <- function(s) sprintf("%d/%02d", s, (s + 1) %% 100)
ANCHORS <- c(2007L, 2021L)

# One comparison: season c against reference r for variable v, tolerance multiplier k.
compare <- function(v, c, r, k = 1) {
  X <- vars[[v]]; cc <- as.character(c); rr <- as.character(r)
  ok <- is.finite(X$x[, cc]) & is.finite(X$x[, rr]) & X$x[, cc] > 0 & X$x[, rr] > 0
  if (sum(ok) < 3) return(NULL)
  xc <- X$x[ok, cc]; xr <- X$x[ok, rr]
  sc <- xc / sum(xc); sr <- xr / sum(xr)
  e <- sc / sr - 1
  tau <- k * (X$tau[ok, cc] + X$tau[ok, rr])
  theta <- pmax(10 * tau, 0.01)
  within <- abs(e) <= tau; beyond <- abs(e) > theta
  w_within <- sum(sr[within]); w_beyond <- sum(sr[beyond])
  label <- if (all(within)) "ALLOCATION" else
    if (w_within >= 0.5 && all(within | beyond)) "PARTIAL" else
    if (w_beyond >= 0.5) "OWN" else "INDETERMINATE"
  data.frame(variable = v, season = lab(c), reference = lab(r), n_dep = sum(ok),
             max_abs_dev = max(abs(e)), median_abs_dev = median(abs(e)),
             share_within_tol = w_within, share_beyond_theta = w_beyond, label = label)
}

refs_for <- function(c, use_prior) {
  out <- list()
  anc <- max(ANCHORS[ANCHORS < c], -Inf)
  if (is.finite(anc)) out$anchor <- anc
  if ((c - 1) %in% seasons) out$chain <- c - 1
  if (use_prior) out$prior <- seasons[seasons < c]
  out
}

classify <- function(k = 1, use_prior = TRUE) {
  detail <- list(); summ <- list()
  for (c in seasons) {
    if (c == min(seasons)) {
      summ[[length(summ) + 1]] <- data.frame(season = lab(c), A = "ANCHOR", Q = "ANCHOR",
        yield = "ANCHOR", A_ref = NA, Q_ref = NA)
      next
    }
    res <- list()
    for (v in c("A", "Q")) {
      rf <- refs_for(c, use_prior); rows <- list()
      for (type in names(rf)) for (r in unique(rf[[type]])) {
        z <- compare(v, c, r, k); if (!is.null(z)) { z$ref_type <- type; rows[[length(rows) + 1]] <- z }
      }
      t <- do.call(rbind, rows); detail[[length(detail) + 1]] <- t
      hit <- function(l) t$label == l
      res[[v]] <- if (any(hit("ALLOCATION"))) c("ALLOCATION", paste(t$reference[hit("ALLOCATION")], collapse = ";")) else
        if (any(hit("PARTIAL"))) c("PARTIAL", paste(t$reference[hit("PARTIAL")], collapse = ";")) else
        if (all(hit("OWN"))) c("OWN", "") else c("INDETERMINATE", "")
    }
    a <- res$A[1]; q <- res$Q[1]
    y <- if (a == "ALLOCATION" && q == "ALLOCATION") "ALLOCATION" else
      if (a == "OWN" && q == "OWN") "OWN" else
      if (a == "INDETERMINATE" || q == "INDETERMINATE") "INDETERMINATE" else "PARTIAL"
    summ[[length(summ) + 1]] <- data.frame(season = lab(c), A = a, Q = q, yield = y,
      A_ref = res$A[2], Q_ref = res$Q[2])
  }
  list(detail = do.call(rbind, detail), summary = do.call(rbind, summ))
}

dir.create("validation/results", showWarnings = FALSE)
variants <- list(main = c(1, TRUE), tau_x2 = c(2, TRUE), no_prior = c(1, FALSE))
verdicts <- list()
for (nm in names(variants)) {
  out <- classify(k = variants[[nm]][1], use_prior = as.logical(variants[[nm]][2]))
  write.csv(out$summary, sprintf("validation/results/q1_by_season_%s.csv", nm), row.names = FALSE)
  if (nm == "main") write.csv(out$detail, "validation/results/q1_comparisons_main.csv", row.names = FALSE)
  s <- out$summary
  n_alloc <- sum(s$yield == "ALLOCATION"); n_own <- sum(s$yield == "OWN")
  eval_s <- s[as.integer(substr(s$season, 1, 4)) >= 2016, ]
  verdict <- if (n_alloc >= 9) "CONFIRMS: largely an allocation" else
    if (n_own >= 9) "CONFIRMS: largely own measurements" else "MIXED"
  verdicts[[nm]] <- data.frame(variant = nm, seasons = nrow(s), allocation = n_alloc,
    partial = sum(s$yield == "PARTIAL"), own = n_own,
    indeterminate = sum(s$yield == "INDETERMINATE"), anchor = sum(s$yield == "ANCHOR"),
    eval_allocation = sum(eval_s$yield == "ALLOCATION"), eval_seasons = nrow(eval_s),
    M = paste(s$season[s$yield %in% c("OWN", "PARTIAL")], collapse = ";"), verdict = verdict)
}
v <- do.call(rbind, verdicts)
write.csv(v, "validation/results/q1_verdict.csv", row.names = FALSE)
print(v[, setdiff(names(v), "M")])
