#!/usr/bin/env Rscript
# Audit path for the MAG soybean input (not run by run_all.R).
#
# Downloads the MAG-DCEA historical series workbook from the Paraguayan open
# data portal, checks its SHA-256, parses sheet SOJA into the long format used
# by data/derived/mag_soy_department.csv, and compares the result by value with
# the distributed derived file.
#
# Usage (from the project root; requires the optional package readxl):
#   Rscript data/download/mag.R              download (if needed), parse, compare
#   Rscript data/download/mag.R --install    also write data/derived/mag_soy_department.csv
#                                            (only if its SHA-256 matches data/MANIFEST.csv)
#   Rscript data/download/mag.R --file=PATH  use a workbook obtained by other means
#
# The workbook is stored in data/download/raw/ (not versioned). A workbook with
# a different SHA-256 is a different vintage: the script stops instead of
# parsing it silently (override with --allow-other-vintage, for inspection only).
#
# Sheet layout assumed by the parser (accepted region):
#   - a header row whose cells hold campaign labels "YYYY/YY" optionally
#     followed by a mark ("*", "**", "(1)", ...);
#   - the nearest non-empty row above it names the block: SUPERFICIE (ha),
#     PRODUCCION (t) or RENDIMIENTO (kg/ha);
#   - the rows below it are departments, up to and excluding the row whose
#     first cell starts with TOTAL.
# Every cell of a department row under a campaign column becomes one row of
# output; empty cells, "-" and non-numeric text are kept with value NA and a
# flag. An unknown department name or a block without TOTAL stops the parser
# (nothing is dropped silently). Marks are resolved against the notes written
# in the sheet; a mark without a note is flagged "SIN_NOTA_EN_HOJA".
# Unverified: the portal returned a maintenance page when this script was
# written, so the parser has been tested only on synthetic matrices.

MAG_URL <- "https://www.datos.gov.py/sites/default/files/1%20-%20SERIEHISTORICA_16_principales.xlsx"
MAG_FILE <- "1 - SERIEHISTORICA_16_principales.xlsx"
MAG_SHA256 <- "003f432d42b530f780f21e6b38bde9ff0b5f3da5a962707ea1c803bea2f9bc17"
MAG_SHEET <- "SOJA"
PROVENANCE <- paste0("mag/cultivos_tres_departamentos/", MAG_FILE, "#", MAG_SHEET, "!")
SOURCE_LABEL <- "MAG-DCEA Síntesis Estadística"
PAT_CAMP <- "^\\s*(\\d{4})/(\\d{2})(.*)$"

BLOCKS <- data.frame(block = c("SUPERFICIE", "PRODUCCION", "RENDIMIENTO"),
                     variable = c("soja_superficie", "soja_produccion", "soja_rendimiento"),
                     unidad = c("ha", "t", "kg/ha"), stringsAsFactors = FALSE)

# Department names (accents, case, spaces and punctuation removed) -> ISO code.
DEPARTMENTS <- c(CONCEPCION = "PY-01", SANPEDRO = "PY-02", CORDILLERA = "PY-03", GUAIRA = "PY-04",
                 CAAGUAZU = "PY-05", CAAZAPA = "PY-06", ITAPUA = "PY-07", MISIONES = "PY-08",
                 PARAGUARI = "PY-09", ALTOPARANA = "PY-10", CENTRAL = "PY-11", NEEMBUCU = "PY-12",
                 AMAMBAY = "PY-13", CANINDEYU = "PY-14", PRESIDENTEHAYES = "PY-15", PTEHAYES = "PY-15",
                 PDTEHAYES = "PY-15", BOQUERON = "PY-16", ALTOPARAGUAY = "PY-17")

norm_name <- function(x) {
  x <- toupper(iconv(x, from = "UTF-8", to = "ASCII//TRANSLIT", sub = ""))
  gsub("[^A-Z]", "", x)
}

# Note text for a mark: a cell starting with the mark (optionally inside
# parentheses for "*" marks) followed by a separator and text. Longer marks
# are matched first so that "*" does not capture the note of "**".
find_note <- function(m, mark) {
  cells <- trimws(m[!is.na(m)])
  esc <- gsub("([][()*+?.\\\\^$|{}])", "\\\\\\1", mark)
  pat <- paste0("^\\(?", esc, "\\)?(?![*)0-9])\\s*[:=.-]?\\s*(.+)$")
  hit <- regmatches(cells, regexec(pat, cells, perl = TRUE))
  hit <- Filter(length, hit)
  if (!length(hit)) return(NA_character_)
  trimws(hit[[1]][2])
}

# Parses a character matrix (sheet read with col_names = FALSE, all text).
parse_mag_matrix <- function(m, provenance = PROVENANCE) {
  m <- as.matrix(m)
  storage.mode(m) <- "character"
  out <- list()
  nonempty <- function(i) any(!is.na(m[i, ]) & nzchar(trimws(m[i, ])))
  for (i in seq_len(nrow(m))) {
    camp_cols <- which(grepl(PAT_CAMP, m[i, ]))
    if (!length(camp_cols)) next
    above <- rev(seq_len(i - 1))
    above <- above[vapply(above, nonempty, logical(1))]
    if (!length(above)) stop(sprintf("Campaign row %d has no block label above it.", i))
    lab <- toupper(iconv(paste(m[above[1], !is.na(m[above[1], ])], collapse = " "), "UTF-8", "ASCII//TRANSLIT"))
    b <- BLOCKS[vapply(BLOCKS$block, function(k) grepl(k, lab, fixed = TRUE), logical(1)), ]
    if (nrow(b) != 1) stop(sprintf("Row %d: block label not recognised: '%s'.", above[1], lab))
    labels <- trimws(m[i, camp_cols])
    year <- as.integer(sub(PAT_CAMP, "\\1", labels))
    mark <- trimws(sub(PAT_CAMP, "\\3", labels))
    note <- vapply(mark, function(k) if (nzchar(k)) find_note(m, k) else NA_character_, character(1))
    mark_flag <- ifelse(!nzchar(mark), NA_character_,
                        paste0("marca", mark, "=", ifelse(is.na(note), "SIN_NOTA_EN_HOJA", note)))
    j <- i + 1
    repeat {
      if (j > nrow(m)) stop(sprintf("Block starting at row %d has no TOTAL row.", i))
      first <- trimws(m[j, 1])
      if (!is.na(first) && grepl("^TOTAL", toupper(first))) break
      if (is.na(first) || !nzchar(first)) stop(sprintf("Row %d: empty department name inside a block.", j))
      geo <- DEPARTMENTS[norm_name(first)]
      if (is.na(geo)) stop(sprintf("Row %d: unknown department '%s'.", j, first))
      raw <- trimws(m[j, camp_cols])
      val <- suppressWarnings(as.numeric(raw))
      cell_flag <- ifelse(is.na(raw) | !nzchar(raw), "celda_vacia",
                   ifelse(raw == "-", "ningun_valor(-)",
                   ifelse(is.na(val), paste0("texto_no_numerico:", raw), NA_character_)))
      flag <- mapply(function(a, b) { z <- c(a, b); z <- z[!is.na(z)]; if (length(z)) paste(z, collapse = "; ") else NA_character_ },
                     mark_flag, cell_flag, USE.NAMES = FALSE)
      out[[length(out) + 1]] <- data.frame(
        fecha = as.Date(sprintf("%d-07-01", year)), id_geo = unname(geo), nivel_geo = "departamento",
        variable = b$variable, valor = val, unidad = b$unidad, fuente = SOURCE_LABEL, frecuencia = "campania",
        periodo_publicado = labels, flag = flag,
        archivo_origen = sprintf("%sR%dC%d", provenance, j, camp_cols), stringsAsFactors = FALSE)
      j <- j + 1
    }
  }
  if (!length(out)) stop("No campaign blocks found.")
  x <- do.call(rbind, out)
  x <- x[order(x$variable, x$id_geo, x$fecha), ]
  key <- paste(x$variable, x$id_geo, x$fecha)
  if (anyDuplicated(key)) stop("Duplicated (variable, department, campaign) in the sheet: ", key[anyDuplicated(key)])
  rownames(x) <- NULL
  x
}

# The derived input keeps yield and area for campaigns 2007/08 onwards.
select_derived <- function(x) {
  x <- x[x$variable %in% c("soja_rendimiento", "soja_superficie") & x$fecha >= as.Date("2007-07-01"), ]
  rownames(x) <- NULL
  x
}

# Writes the derived file in the exact byte format of the distributed
# data/derived/mag_soy_department.csv: unquoted header; character columns in
# double quotes (embedded quotes doubled); dates and numbers unquoted, numbers
# with up to 15 significant digits; missing values as unquoted NA; UTF-8; "\n"
# line endings on every platform (binary connection). utils::write.csv() would
# quote the header and is therefore not used.
write_mag_derived <- function(x, path) {
  if (!isTRUE(l10n_info()[["UTF-8"]])) stop("write_mag_derived() needs a UTF-8 locale to write UTF-8 bytes.")
  con <- file(path, open = "wb")
  on.exit(close(con))
  writeLines(paste(names(x), collapse = ","), con, sep = "\n")
  utils::write.table(x, con, sep = ",", eol = "\n", quote = TRUE, qmethod = "double", na = "NA",
                     row.names = FALSE, col.names = FALSE)
  invisible(path)
}

compare_by_value <- function(new, old_path, tol = 1e-8) {
  old <- utils::read.csv(old_path, encoding = "UTF-8", stringsAsFactors = FALSE)
  k <- function(d) paste(d$variable, d$id_geo, as.character(d$fecha))
  a <- new[match(k(old), k(new)), ]
  issues <- c(
    if (nrow(new) != nrow(old)) sprintf("rows: parsed %d, distributed %d", nrow(new), nrow(old)),
    if (anyNA(match(k(old), k(new)))) sprintf("%d distributed keys missing from the parse", sum(is.na(match(k(old), k(new))))))
  if (!length(issues)) {
    dv <- abs(a$valor - old$valor)
    if (!identical(is.na(a$valor), is.na(old$valor)) || any(dv[!is.na(dv)] > tol)) issues <- c(issues, "values differ")
    for (col in c("periodo_publicado", "flag", "archivo_origen", "unidad")) {
      if (!identical(ifelse(is.na(a[[col]]), "<NA>", a[[col]]), ifelse(is.na(old[[col]]), "<NA>", old[[col]])))
        issues <- c(issues, paste(col, "differs"))
    }
  }
  issues
}

main <- function(args) {
  root <- normalizePath(".", mustWork = TRUE)
  if (!file.exists(file.path(root, "code", "R", "io.R"))) stop("Run from the project root.")
  source(file.path(root, "code", "R", "io.R"))
  if (!requireNamespace("readxl", quietly = TRUE)) stop("Install the optional package readxl to parse the MAG workbook.")
  given <- sub("^--file=", "", grep("^--file=", args, value = TRUE))
  path <- if (length(given)) given[[1]] else file.path(root, "data", "download", "raw", MAG_FILE)
  if (!file.exists(path)) {
    dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
    message("Downloading ", MAG_URL)
    utils::download.file(MAG_URL, path, mode = "wb", quiet = TRUE)
  }
  h <- unname(sha256_file(path))
  if (h != MAG_SHA256) {
    msg <- sprintf("SHA-256 %s differs from the expected %s (different vintage, or a portal error page).", h, MAG_SHA256)
    if (!"--allow-other-vintage" %in% args) stop(msg, call. = FALSE)
    warning(msg, call. = FALSE)
  }
  m <- readxl::read_excel(path, sheet = MAG_SHEET, col_names = FALSE, col_types = "text", .name_repair = "minimal")
  x <- select_derived(parse_mag_matrix(m))
  dest <- file.path(root, DERIVED_FILES[["mag"]])
  if (file.exists(dest)) {
    issues <- compare_by_value(x, dest)
    message(if (length(issues)) paste("Differences with the distributed file:", paste(issues, collapse = "; "))
            else "Parsed workbook matches the distributed derived file by value.")
  }
  if ("--install" %in% args) {
    # Write to a temporary file first; replace the derived input only if the
    # bytes match data/MANIFEST.csv. A mismatch leaves the existing file
    # untouched and keeps the candidate in data/download/raw/ for inspection.
    raw_dir <- file.path(root, "data", "download", "raw")
    dir.create(raw_dir, recursive = TRUE, showWarnings = FALSE)
    tmp <- tempfile("mag_soy_department_", tmpdir = raw_dir, fileext = ".csv")
    write_mag_derived(x, tmp)
    man <- read_manifest(root)
    ok <- unname(sha256_file(tmp)) == man$sha256[man$input == "mag"]
    if (!ok) {
      message("The rebuilt file's SHA-256 DOES NOT match data/MANIFEST.csv; ", DERIVED_FILES[["mag"]],
              " was not modified. Candidate kept at ", tmp, ". Compare it by value with the distributed ",
              "file before adopting it as a new vintage.")
      quit(save = "no", status = 1)
    }
    # Same file system (both under the repository): rename replaces atomically.
    if (!file.rename(tmp, dest)) {
      if (!file.copy(tmp, dest, overwrite = TRUE)) stop("Could not write ", dest)
      unlink(tmp)
    }
    if (unname(sha256_file(dest)) != man$sha256[man$input == "mag"]) stop("SHA-256 of ", dest, " changed while copying.")
    message("Wrote ", DERIVED_FILES[["mag"]], "; SHA-256 matches data/MANIFEST.csv.")
  }
  invisible(x)
}

if (sys.nframe() == 0L) main(commandArgs(trailingOnly = TRUE))
