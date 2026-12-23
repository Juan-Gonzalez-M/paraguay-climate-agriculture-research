# Q2 step 1a (SPEC v2 sections 2-3): verify the PAM file, cross-check IBGE microregion
# membership against it, and write the merge list for post-2001 municipalities from the
# availability pattern only (symbols), before any yield is computed.
# Base R + jsonlite. Run from projects/42-agri-index-insurance:
#   Rscript --vanilla validation/code/q2_01_ingest.R

PAM <- "validation/data/raw/pam_1612_n6_ms_pr_2001_2025.json"
SHA <- "6788b4f402b7463d028655f6808ed05b4b1863ad4c39ebeb00c4b29503d30786"
h <- system2("shasum", c("-a", "256", PAM), stdout = TRUE)
if (strsplit(h, " ")[[1]][1] != SHA) stop("PAM SHA-256 differs from the registered vintage")
cat("PAM SHA-256 verified\n")

j <- jsonlite::fromJSON(PAM)
j <- j[-1, c("D1C", "D1N", "D2C", "D3C", "V")]
names(j) <- c("muni_code", "muni_name", "var", "year", "V")
j$year <- as.integer(j$year)
j$status <- ifelse(j$V == "-", "zero", ifelse(grepl("^[0-9]+([.][0-9]+)?$", j$V), "value", "missing"))
j$symbol <- ifelse(j$status == "value", "", j$V)
saveRDS(j, "validation/data/pam_raw_parsed.rds")
cat("rows:", nrow(j), " municipalities:", length(unique(j$muni_code)),
    " years:", paste(range(j$year), collapse = "-"), "\n")
print(table(j$symbol[j$status != "value"]))

# Membership cross-check (codes and names).
m <- read.csv("validation/data/ibge_microregion_membership.csv", colClasses = "character")
pam_names <- unique(j[, c("muni_code", "muni_name")])
x <- merge(m, pam_names, by = "muni_code", all.x = TRUE, suffixes = c("", "_pam"))
x$in_pam <- !is.na(x$muni_name_pam)
x$name_match <- x$in_pam & mapply(function(a, b) grepl(a, b, fixed = TRUE), x$muni_name, x$muni_name_pam)
cat("membership rows:", nrow(m), " in PAM:", sum(x$in_pam), " name match:", sum(x$name_match), "\n")
if (any(!x$name_match)) print(x[!x$name_match, c("micro_id", "muni_code", "muni_name", "muni_name_pam")])
ms_pam <- unique(pam_names$muni_code[substr(pam_names$muni_code, 1, 2) == "50"])
cat("MS municipalities in PAM:", length(ms_pam), " not in membership:",
    paste(setdiff(ms_pam, m$muni_code), collapse = ","), "\n")
write.csv(x[, c("micro_id", "muni_code", "muni_name", "muni_name_pam", "in_pam", "name_match")],
          "validation/results/q2_membership_check.csv", row.names = FALSE)

# Availability of planted area (var 109) by municipality: municipalities whose early years
# are all non-value (missing symbol) are candidate post-2001 creations.
a <- j[j$var == "109" & j$muni_code %in% m$muni_code, ]
first_obs <- tapply(ifelse(a$status != "missing", a$year, NA), a$muni_code, min, na.rm = TRUE)
miss_years <- tapply(a$status == "missing", a$muni_code, sum)
cand <- names(first_obs)[first_obs > 2001]
av <- data.frame(muni_code = names(first_obs), first_non_missing = as.integer(first_obs),
                 n_missing_years = as.integer(miss_years[names(first_obs)]))
av <- merge(av, m[, c("micro_id", "muni_code", "muni_name")], by = "muni_code")
print(av[av$n_missing_years > 0, ])
cat("post-2001 candidates (first non-missing > 2001):", paste(cand, collapse = ","), "\n")
