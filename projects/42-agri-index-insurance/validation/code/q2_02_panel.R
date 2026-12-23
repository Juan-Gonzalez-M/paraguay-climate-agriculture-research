# Q2 step 1-3 (SPEC v2 sections 2, 3, 6): tidy PAM panel, eligibility, BR set yields and
# coverage, PAM context diagnostic, calibration pairs and rho_cal. Does not read MAG.
# Base R + sf. Run from projects/42-agri-index-insurance (after q2_01_ingest.R):
#   Rscript --vanilla validation/code/q2_02_panel.R
# Choices: validation/DEVIATIONS.md (2026-12-01 20:46, before the Q2 estimate).

j <- readRDS("validation/data/pam_raw_parsed.rds")
mem <- read.csv("validation/data/ibge_microregion_membership.csv", colClasses = "character")
mrg <- read.csv("validation/data/pam_merge_list.csv", colClasses = "character")
M_SEASONS <- c(2008L, 2009L, 2014L, 2019L, 2021L, 2024L)   # MAG fecha year; DEVIATIONS (Q1)
TRAIN <- 2008:2016                                          # PAM years
lab <- function(s) sprintf("%d/%02d", s, (s + 1) %% 100)   # MAG season label from fecha year
NEW <- c("5003900", "5006275")

# ---- Tidy panel (all 478 municipalities) -------------------------------------------------
j$num <- ifelse(j$status == "value", suppressWarnings(as.numeric(j$V)), ifelse(j$status == "zero", 0, NA))
vn <- c("109" = "planted_ha", "216" = "harvested_ha", "214" = "production_t", "112" = "yield_pam_kg_ha")
key <- paste(j$muni_code, j$year)
tidy <- unique(j[, c("muni_code", "muni_name", "year")])
tk <- paste(tidy$muni_code, tidy$year)
for (v in names(vn)) {
  s <- j$var == v
  tidy[[vn[v]]] <- j$num[s][match(tk, key[s])]
  tidy[[paste0("sym_", vn[v])]] <- j$symbol[s][match(tk, key[s])]
}
tidy$season <- lab(tidy$year - 1L)
tidy <- tidy[order(tidy$muni_code, tidy$year), ]
write.csv(tidy, "validation/data/pam_tidy.csv", row.names = FALSE)

# ---- Units: municipalities, with the merged comparable area -----------------------------
mem$unit <- ifelse(mem$muni_code %in% mrg$muni_code, mrg$amc_id[1], mem$muni_code)
mem$group <- mem$micro_id
mem$group[mem$muni_code %in% mrg$muni_code] <- mrg$assigned_micro_id[1]
study <- c("50009" = "PY-01", "50010" = "PY-13", "50011" = "PY-14", "41022" = "PY-10", "41024" = "PY-10")
mem$set <- ifelse(mem$micro_id %in% names(study), study[mem$micro_id], paste0("MR-", mem$group))
p <- tidy[tidy$muni_code %in% mem$muni_code, ]
p$unit <- mem$unit[match(p$muni_code, mem$muni_code)]
# A post-2001 municipality's pre-creation missing years contribute zero (territory sat in parents).
pre <- p$muni_code %in% NEW & is.na(p$planted_ha)
p[pre, c("planted_ha", "harvested_ha", "production_t")] <- 0
agg <- function(x) if (any(is.na(x))) NA_real_ else sum(x)
U <- aggregate(cbind(planted_ha, harvested_ha, production_t) ~ unit + year, data = p,
               FUN = agg, na.action = na.pass)
U$set <- mem$set[match(U$unit, mem$unit)]
U$valid <- !is.na(U$planted_ha) & U$planted_ha > 0 & !is.na(U$production_t)

# ---- Eligibility (training information only) ---------------------------------------------
tr <- U[U$year %in% TRAIN, ]
el <- data.frame(unit = sort(unique(U$unit)))
el$set <- mem$set[match(el$unit, mem$unit)]
el$train_mean_planted <- as.numeric(tapply(tr$planted_ha, tr$unit, mean, na.rm = TRUE)[el$unit])
el$train_valid_years <- as.integer(tapply(tr$valid, tr$unit, sum)[el$unit])
el$eligible <- el$train_mean_planted >= 1000 & el$train_valid_years >= 7
el$unit_name <- ifelse(el$unit == "AMC-MS-1", "Comparable area AMC-MS-1",
                       mem$muni_name[match(el$unit, mem$unit)])
write.csv(el, "validation/results/q2_eligibility.csv", row.names = FALSE)

sets <- data.frame(set = sort(unique(el$set)))
sets$n_members <- as.integer(table(el$set)[sets$set])
sets$total_train_planted <- as.numeric(tapply(el$train_mean_planted, el$set, sum, na.rm = TRUE)[sets$set])
sets$n_eligible <- as.integer(tapply(el$eligible, el$set, sum)[sets$set])
sets$eligible_train_planted <- as.numeric(tapply(el$train_mean_planted * el$eligible, el$set, sum, na.rm = TRUE)[sets$set])
sets$valid <- sets$n_eligible >= 3 & sets$eligible_train_planted >= 10000
sets$role <- ifelse(grepl("^PY", sets$set), "study", "calibration")
sets$calib_candidate <- sets$role == "calibration" & sets$total_train_planted >= 10000
print(sets)

# ---- Set yields and coverage --------------------------------------------------------------
E <- U[U$unit %in% el$unit[el$eligible], ]
E$w <- el$train_mean_planted[match(E$unit, el$unit)]
E$ok_h <- E$valid & !is.na(E$harvested_ha) & E$harvested_ha > 0
E$ok_p <- E$valid
sy <- do.call(rbind, lapply(split(E, list(E$set, E$year), drop = TRUE), function(d) {
  data.frame(set = d$set[1], pam_year = d$year[1], season = lab(d$year[1] - 1L),
             yield_harv = 1000 * sum(d$production_t[d$ok_h]) / sum(d$harvested_ha[d$ok_h]),
             yield_plant = 1000 * sum(d$production_t[d$ok_p]) / sum(d$planted_ha[d$ok_p]),
             n_units = sum(d$ok_p), n_eligible = nrow(d),
             coverage = sum(d$w[d$ok_p]) / sum(d$w))
}))
sy <- sy[order(sy$set, sy$pam_year), ]
write.csv(sy, "validation/results/q2_set_yields.csv", row.names = FALSE)
cat("min coverage by set:\n"); print(tapply(sy$coverage, sy$set, min))

# ---- PAM context diagnostic (section 6) ---------------------------------------------------
E <- E[order(E$unit, E$year), ]
E$yield <- ifelse(E$ok_p, 1000 * E$production_t / E$planted_ha, NA)
prev <- function(x, u) c(NA, ifelse(u[-1] == u[-length(u)], x[-length(x)], NA))
for (v in c("planted_ha", "production_t", "yield")) E[[paste0("prev_", v)]] <- prev(E[[v]], E$unit)
same <- function(v) { ok <- !is.na(E[[v]]) & !is.na(E[[paste0("prev_", v)]]) & E[[v]] > 0
  c(n = sum(ok), share_equal_prev = mean(abs(E[[v]][ok] - E[[paste0("prev_", v)]][ok]) < 1e-9)) }
ctx1 <- do.call(rbind, lapply(c("planted_ha", "production_t", "yield"), function(v)
  data.frame(variable = v, t(same(v)))))
print(ctx1)
E$r_area <- E$planted_ha / E$prev_planted_ha; E$r_yield <- E$yield / E$prev_yield
rr <- do.call(rbind, lapply(split(E[E$set %in% sets$set[sets$valid], ], list(E$set[E$set %in% sets$set[sets$valid]], E$year[E$set %in% sets$set[sets$valid]]), drop = TRUE), function(d) {
  ra <- d$r_area[is.finite(d$r_area) & d$r_area > 0]; ry <- d$r_yield[is.finite(d$r_yield) & d$r_yield > 0]
  data.frame(set = d$set[1], pam_year = d$year[1], n = length(ry),
             rel_range_area = if (length(ra) >= 2) max(ra) / min(ra) - 1 else NA,
             rel_range_yield = if (length(ry) >= 2) max(ry) / min(ry) - 1 else NA)
}))
rr <- rr[rr$pam_year > 2001, ]
rr$common_factor_area <- rr$rel_range_area < 0.01; rr$common_factor_yield <- rr$rel_range_yield < 0.01
write.csv(rr, "validation/results/q2_pam_relrange.csv", row.names = FALSE)
ctx <- rbind(ctx1, data.frame(variable = c("relrange_area_lt_1pct", "relrange_yield_lt_1pct"),
  n = c(sum(!is.na(rr$rel_range_area)), sum(!is.na(rr$rel_range_yield))),
  share_equal_prev = c(mean(rr$common_factor_area, na.rm = TRUE), mean(rr$common_factor_yield, na.rm = TRUE))))
names(ctx)[3] <- "share"
write.csv(ctx, "validation/results/q2_pam_context.csv", row.names = FALSE)
cat("relative range: min yield", min(rr$rel_range_yield, na.rm = TRUE), " median", median(rr$rel_range_yield, na.rm = TRUE), "\n")

# ---- l: 100 dlog yield minus cross-unit mean, BR side -------------------------------------
ell <- function(sy, units, col) {
  W <- tapply(sy[[col]], list(sy$set, sy$pam_year), identity)[units, , drop = FALSE]
  D <- 100 * (log(W[, -1, drop = FALSE]) - log(W[, -ncol(W), drop = FALSE]))
  sweep(D, 2, colMeans(D, na.rm = TRUE))      # columns: PAM year of arrival
}
study_sets <- c("PY-01", "PY-13", "PY-14", "PY-10")
calib <- sets$set[sets$calib_candidate & sets$valid]
cat("calibration microregions:", paste(calib, collapse = ","), "\n")
saveRDS(list(sets = sets, sy = sy, study_sets = study_sets, calib = calib),
        "validation/data/q2_panel.rds")
Lc <- ell(sy, calib, "yield_harv")
Mcols <- as.character(M_SEASONS + 1L)

# ---- Distances (MS mesh, EPSG:5880) and calibration pairs ---------------------------------
suppressMessages(library(sf))
g <- st_read("validation/data/geo/ms/MS_Municipios_2022.shp", quiet = TRUE)
g <- st_transform(g, 5880)
gm <- merge(g, mem[, c("muni_code", "set")], by.x = "CD_MUN", by.y = "muni_code")
cent <- sapply(split(gm, gm$set), function(d) st_coordinates(st_centroid(st_union(d))))
cent <- t(cent); colnames(cent) <- c("x", "y")
py <- st_sfc(st_point(c(-57, -23)), st_point(c(-55.75, -22.53)), st_point(c(-55.143055555556, -24.219722222222)), crs = 4326)
pyx <- st_coordinates(st_transform(py, 5880)); rownames(pyx) <- c("PY-01", "PY-13", "PY-14")
d_ref <- sqrt(rowSums((pyx - cent[rownames(pyx), ])^2)) / 1000
cat("PY-BR reference distances (km):\n"); print(round(d_ref, 1))
pairs <- t(combn(calib, 2))
cp <- data.frame(a = pairs[, 1], b = pairs[, 2])
cp$dist_km <- sqrt((cent[cp$a, "x"] - cent[cp$b, "x"])^2 + (cent[cp$a, "y"] - cent[cp$b, "y"])^2) / 1000
ar <- sets$eligible_train_planted[match(cp$a, sets$set)] / sets$eligible_train_planted[match(cp$b, sets$set)]
cp$area_ratio <- pmax(ar, 1 / ar)
cp$dist_ok <- sapply(cp$dist_km, function(d) any(d >= 0.5 * d_ref & d <= 1.5 * d_ref))
cp$used <- cp$dist_ok & cp$area_ratio <= 3
pc <- function(x, y) { ok <- is.finite(x) & is.finite(y); if (sum(ok) < 3) NA else cor(x[ok], y[ok]) }
cp$rho_M <- mapply(function(a, b) pc(Lc[a, Mcols], Lc[b, Mcols]), cp$a, cp$b)
cp$rho_all <- mapply(function(a, b) pc(Lc[a, as.character(2009:2025)], Lc[b, as.character(2009:2025)]), cp$a, cp$b)
Mx <- setdiff(Mcols, "2022")
cp$rho_M_no2122 <- mapply(function(a, b) pc(Lc[a, Mx], Lc[b, Mx]), cp$a, cp$b)
write.csv(cp, "validation/results/q2_calibration_pairs.csv", row.names = FALSE)
print(cp)
rho_cal <- median(cp$rho_M[cp$used], na.rm = TRUE)
rho_min <- max(0.20, rho_cal / 2)
cal <- data.frame(n_calib_units = length(calib), n_pairs = nrow(cp), n_used = sum(cp$used),
                  d_ref_min = min(d_ref), d_ref_max = max(d_ref),
                  rho_cal = rho_cal, rho_cal_all = median(cp$rho_all[cp$used], na.rm = TRUE),
                  rho_cal_M_no2122 = median(cp$rho_M_no2122[cp$used], na.rm = TRUE), rho_min = rho_min)
write.csv(cal, "validation/results/q2_calibration_summary.csv", row.names = FALSE)
print(cal)

# ---- Sensitivity (DEVIATIONS 20:48): calibration l demeaned by the BR study-set mean -------
W <- tapply(sy$yield_harv, list(sy$set, sy$pam_year), identity)
D <- 100 * (log(W[, -1, drop = FALSE]) - log(W[, -ncol(W), drop = FALSE]))
Lx <- sweep(D[calib, , drop = FALSE], 2, colMeans(D[study_sets, , drop = FALSE], na.rm = TRUE))
cp$rho_M_ext <- mapply(function(a, b) pc(Lx[a, Mcols], Lx[b, Mcols]), cp$a, cp$b)
cp$rho_all_ext <- mapply(function(a, b) pc(Lx[a, as.character(2009:2025)], Lx[b, as.character(2009:2025)]), cp$a, cp$b)
write.csv(cp, "validation/results/q2_calibration_pairs.csv", row.names = FALSE)
cal$rho_cal_ext <- median(cp$rho_M_ext[cp$used], na.rm = TRUE)
cal$rho_min_ext <- max(0.20, cal$rho_cal_ext / 2)
write.csv(cal, "validation/results/q2_calibration_summary.csv", row.names = FALSE)
print(cp[, c("a", "b", "used", "rho_M", "rho_M_ext", "rho_all_ext")]); print(cal[, c("rho_cal", "rho_min", "rho_cal_ext", "rho_min_ext")])
