# code/prepare_inputs.R must never change data/derived/ unless every source
# file is present, every hash checks and every staged file verifies. Runs the
# script on a temporary copy of the repository; the source files are SYNTHETIC
# (one row taken from the distributed derived file), no real source is used.

repo_root <- normalizePath(file.path(testthat::test_path(), "..", ".."))

copy_repo <- function() {
  dst <- tempfile("paii-prepare-")
  dir.create(file.path(dst, "code", "R"), recursive = TRUE)
  dir.create(file.path(dst, "data", "derived"), recursive = TRUE)
  file.copy(file.path(repo_root, "code", "prepare_inputs.R"), file.path(dst, "code"))
  file.copy(list.files(file.path(repo_root, "code", "R"), full.names = TRUE), file.path(dst, "code", "R"))
  file.copy(file.path(repo_root, "data", "MANIFEST.csv"), file.path(dst, "data"))
  file.copy(list.files(file.path(repo_root, "data", "derived"), full.names = TRUE), file.path(dst, "data", "derived"))
  dst
}

run_prepare <- function(repo, source_dir, extra = character()) {
  out <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"),
                                  c("--vanilla", "code/prepare_inputs.R", paste0("--source-dir=", source_dir), extra),
                                  stdout = TRUE, stderr = TRUE, env = character()))
  # system2 with stdout = TRUE returns the exit status as an attribute.
  status <- attr(out, "status")
  list(status = if (is.null(status)) 0L else status, out = out)
}

derived_hashes <- function(repo) {
  f <- sort(list.files(file.path(repo, "data", "derived"), full.names = TRUE))
  stats::setNames(unname(sha256_file(f)), basename(f))
}

test_that("a one-row MAG source and a missing CHIRPS file leave data/derived intact", {
  repo <- copy_repo()
  on.exit(unlink(repo, recursive = TRUE), add = TRUE)
  before <- derived_hashes(repo)
  src <- file.path(repo, "sources")
  dir.create(src)
  # One MAG row that passes the selection rule, so a write-before-validate
  # script would replace the distributed file with a one-row file.
  writeLines(readLines(file.path(repo, "data", "derived", "mag_soy_department.csv"), n = 2L, encoding = "UTF-8"),
             file.path(src, "agro_mag_departamental.csv"), useBytes = TRUE)
  old <- setwd(repo)
  on.exit(setwd(old), add = TRUE)
  r <- run_prepare(repo, src)
  expect_false(r$status == 0L)
  expect_true(any(grepl("Missing source file", r$out)))
  expect_identical(derived_hashes(repo), before)
  expect_false(any(grepl("staging", list.files(file.path(repo, "data"), all.files = TRUE))))
})

test_that("sources that are all present but do not match the manifest leave data/derived intact", {
  repo <- copy_repo()
  on.exit(unlink(repo, recursive = TRUE), add = TRUE)
  before <- derived_hashes(repo)
  src <- file.path(repo, "sources")
  dir.create(src)
  # Each synthetic source is the header plus the first data row of the
  # distributed derived file: selections are non-empty, hashes differ.
  man <- read_manifest(repo)
  for (i in seq_len(nrow(man))) {
    writeLines(readLines(file.path(repo, man$file[i]), n = 2L, encoding = "UTF-8"),
               file.path(src, man$source_file[i]), useBytes = TRUE)
  }
  old <- setwd(repo)
  on.exit(setwd(old), add = TRUE)
  r <- run_prepare(repo, src)
  expect_false(r$status == 0L)
  expect_true(any(grepl("Source SHA-256 differs", r$out)))
  expect_identical(derived_hashes(repo), before)
  expect_false(any(grepl("staging", list.files(file.path(repo, "data"), all.files = TRUE))))
})

test_that("a staged file that fails verification leaves data/derived intact and no staging residue", {
  repo <- copy_repo()
  on.exit(unlink(repo, recursive = TRUE), add = TRUE)
  before <- derived_hashes(repo)
  src <- file.path(repo, "sources")
  dir.create(src)
  man <- read_manifest(repo)
  for (i in seq_len(nrow(man))) {
    writeLines(readLines(file.path(repo, man$file[i]), n = 2L, encoding = "UTF-8"),
               file.path(src, man$source_file[i]), useBytes = TRUE)
  }
  # The temporary manifest accepts these synthetic sources, so step 1 passes
  # and the failure happens only when the staged files are checked.
  man$source_sha256 <- unname(sha256_file(file.path(src, man$source_file)))
  utils::write.csv(man, file.path(repo, "data", "MANIFEST.csv"), row.names = FALSE)
  old <- setwd(repo)
  on.exit(setwd(old), add = TRUE)
  r <- run_prepare(repo, src)
  expect_false(r$status == 0L)
  expect_true(any(grepl("Derived file differs", r$out)))
  expect_identical(derived_hashes(repo), before)
  expect_false(any(grepl("staging", list.files(file.path(repo, "data"), all.files = TRUE))))
})

test_that("when every check passes (deliberate --write-manifest) the staged files replace data/derived", {
  repo <- copy_repo()
  on.exit(unlink(repo, recursive = TRUE), add = TRUE)
  src <- file.path(repo, "sources")
  dir.create(src)
  man <- read_manifest(repo)
  for (i in seq_len(nrow(man))) {
    writeLines(readLines(file.path(repo, man$file[i]), n = 2L, encoding = "UTF-8"),
               file.path(src, man$source_file[i]), useBytes = TRUE)
  }
  old <- setwd(repo)
  on.exit(setwd(old), add = TRUE)
  r <- run_prepare(repo, src, "--write-manifest")
  expect_equal(r$status, 0L)
  new_man <- read_manifest(repo)
  expect_equal(new_man$rows, rep("1", 4L))
  expect_equal(unname(sha256_file(file.path(repo, new_man$file))), new_man$sha256)
  expect_false(any(grepl("staging", list.files(file.path(repo, "data"), all.files = TRUE))))
})
