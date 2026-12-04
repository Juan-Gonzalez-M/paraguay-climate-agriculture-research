source(file.path(normalizePath(file.path(testthat::test_path(), "..", "..")), "data", "download", "mag.R"), local = TRUE)

# A SYNTHETIC sheet: two blocks, two departments, three campaigns, notes below.
synthetic_sheet <- function() {
  m <- matrix(NA_character_, nrow = 14, ncol = 4)
  m[1, 1] <- "SOJA - SUPERFICIE (ha)"
  m[2, ] <- c("Departamento", "2006/07", "2007/08*", "2008/09")
  m[3, ] <- c("Concepción", "100", "110.5", "")
  m[4, ] <- c("Pdte. Hayes", "-", "20", "21")
  m[5, ] <- c("TOTAL", "100", "130.5", "21")
  m[7, 1] <- "RENDIMIENTO (kg/ha)"
  m[8, ] <- c("Departamento", "2006/07", "2007/08*", "2008/09(1)")
  m[9, ] <- c("CONCEPCION", "2000", "2100", "s/d")
  m[10, ] <- c("Presidente Hayes", "1500", "1600", "1700")
  m[11, ] <- c("Total", NA, NA, NA)
  m[13, 1] <- "* Datos del Censo"
  m
}

test_that("the MAG parser reads blocks, departments and cell coordinates", {
  x <- parse_mag_matrix(synthetic_sheet(), provenance = "book#S!")
  expect_equal(nrow(x), 12L)
  expect_equal(sort(unique(x$variable)), c("soja_rendimiento", "soja_superficie"))
  expect_equal(sort(unique(x$id_geo)), c("PY-01", "PY-15"))
  r <- x[x$variable == "soja_superficie" & x$id_geo == "PY-01" & x$fecha == as.Date("2007-07-01"), ]
  expect_equal(r$valor, 110.5)
  expect_equal(r$archivo_origen, "book#S!R3C3")
  expect_equal(r$periodo_publicado, "2007/08*")
  expect_equal(r$flag, "marca*=Datos del Censo")
  expect_equal(r$unidad, "ha")
})

test_that("the MAG parser keeps empty, dash and text cells with flags", {
  x <- parse_mag_matrix(synthetic_sheet())
  f <- function(v, g, y) x[x$variable == v & x$id_geo == g & format(x$fecha, "%Y") == y, ]
  expect_true(is.na(f("soja_superficie", "PY-01", "2008")$valor))
  expect_equal(f("soja_superficie", "PY-01", "2008")$flag, "celda_vacia")
  expect_equal(f("soja_superficie", "PY-15", "2006")$flag, "ningun_valor(-)")
  expect_equal(f("soja_rendimiento", "PY-01", "2008")$flag, "marca(1)=SIN_NOTA_EN_HOJA; texto_no_numerico:s/d")
  expect_true(is.na(f("soja_rendimiento", "PY-15", "2007")$flag) == FALSE)
  expect_true(is.na(f("soja_rendimiento", "PY-15", "2006")$flag))
  expect_equal(nrow(select_derived(x)), 8L)
})

test_that("the MAG parser stops on unknown departments and missing TOTAL", {
  m <- synthetic_sheet(); m[4, 1] <- "Atlantis"
  expect_error(parse_mag_matrix(m), "unknown department")
  m <- synthetic_sheet(); m[11, 1] <- "Otro"
  expect_error(parse_mag_matrix(m), "unknown department|no TOTAL")
  m <- synthetic_sheet(); m[11, 1] <- NA; m[13, 1] <- NA
  expect_error(parse_mag_matrix(m), "empty department|no TOTAL")
})

test_that("the MAG writer uses the byte format of the distributed derived file", {
  x <- parse_mag_matrix(synthetic_sheet(), provenance = "book#S!")
  x$flag[1] <- 'with "quotes", and a comma'
  p <- tempfile(fileext = ".csv")
  on.exit(unlink(p))
  write_mag_derived(x, p)
  bytes <- readBin(p, "raw", file.size(p))
  expect_false(any(bytes == as.raw(13)))                       # "\n" line endings only
  lines <- readLines(p, encoding = "UTF-8")
  expect_equal(lines[1], paste(names(x), collapse = ","))       # unquoted header
  expect_match(lines[2], '^[0-9]{4}-07-01,"PY-')               # unquoted date, quoted strings
  expect_true(any(grepl(',NA,', lines)))                        # unquoted NA
  y <- utils::read.csv(p, encoding = "UTF-8", stringsAsFactors = FALSE, colClasses = c(fecha = "Date"))
  expect_equal(y$flag, x$flag)
  expect_equal(y$valor, x$valor)
  # Writing what was read back reproduces the same bytes.
  p2 <- tempfile(fileext = ".csv")
  on.exit(unlink(p2), add = TRUE)
  write_mag_derived(y, p2)
  expect_identical(unname(tools::md5sum(p2)), unname(tools::md5sum(p)))
})
