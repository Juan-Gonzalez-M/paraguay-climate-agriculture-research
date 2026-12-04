# Input/output helpers. Base R only (openssl is used for hashing when installed).

# Derived inputs consumed by the analysis, by role. Paths are relative to the
# project root (projects/42-agri-index-insurance).
DERIVED_FILES <- c(
  mag      = "data/derived/mag_soy_department.csv",
  chirps   = "data/derived/chirps_precipitation_dec_feb.csv",
  modis    = "data/derived/modis_ndvi_nov_jan.csv",
  calendar = "data/derived/calendar_soy_zafra.csv"
)

# SHA-256 of a file. Uses openssl when available; otherwise the system tools
# `sha256sum` (GNU coreutils) or `shasum -a 256` (Perl, macOS).
sha256_file <- function(path) {
  vapply(path, function(p) {
    if (!file.exists(p)) stop("File not found: ", p)
    if (requireNamespace("openssl", quietly = TRUE)) {
      con <- file(p, "rb")
      on.exit(close(con))
      return(as.character(openssl::sha256(con)))
    }
    tool <- Sys.which("sha256sum")
    out <- if (nzchar(tool)) {
      system2(tool, shQuote(p), stdout = TRUE)
    } else if (nzchar(Sys.which("shasum"))) {
      system2("shasum", c("-a", "256", shQuote(p)), stdout = TRUE)
    } else {
      stop("No SHA-256 tool available: install the 'openssl' R package, sha256sum or shasum.")
    }
    sub("[[:space:]].*$", "", out[[1]])
  }, character(1), USE.NAMES = FALSE)
}

# Same reader as the reference implementation.
read_input <- function(path) utils::read.csv(path, check.names = FALSE, encoding = "UTF-8")

# Same writer as the reference implementation (no row names, NA as empty).
write_table <- function(x, dir, name) {
  utils::write.csv(x, file.path(dir, name), row.names = FALSE, na = "")
}

read_manifest <- function(root) {
  utils::read.csv(file.path(root, "data", "MANIFEST.csv"), check.names = FALSE,
                  encoding = "UTF-8", colClasses = "character")
}

# Checks that every derived input exists and matches data/MANIFEST.csv.
# Returns the manifest rows in DERIVED_FILES order. Stops with instructions
# when a file is missing.
check_derived_inputs <- function(root) {
  man <- read_manifest(root)
  paths <- file.path(root, DERIVED_FILES)
  missing <- names(DERIVED_FILES)[!file.exists(paths)]
  if (length(missing)) {
    msg <- paste0("Missing derived input(s): ", paste(DERIVED_FILES[missing], collapse = ", "), ".")
    if ("mag" %in% missing) {
      msg <- paste0(msg, "\nTo obtain data/derived/mag_soy_department.csv run, from the project root:\n",
                    "  Rscript data/download/mag.R --install\n",
                    "(downloads the public MAG workbook from datos.gov.py, verifies its SHA-256 and ",
                    "parses the SOJA sheet; requires the 'readxl' package). See data/README.md.")
    }
    stop(msg, call. = FALSE)
  }
  idx <- match(DERIVED_FILES, man$file)
  if (anyNA(idx)) stop("data/MANIFEST.csv lacks rows for: ", paste(DERIVED_FILES[is.na(idx)], collapse = ", "))
  man <- man[idx, ]
  sha <- sha256_file(paths)
  bad <- sha != man$sha256
  if (any(bad)) {
    stop("SHA-256 mismatch against data/MANIFEST.csv for: ", paste(DERIVED_FILES[bad], collapse = ", "),
         "\nThe analysis only runs on the documented derived inputs.", call. = FALSE)
  }
  rownames(man) <- names(DERIVED_FILES)
  man
}
