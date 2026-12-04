# Data

`run_all.R` reads only the four files in `data/derived/`. Each is checked
against its SHA-256 in `data/MANIFEST.csv` before the analysis starts; a
missing or modified file stops the run with a message.

| Role | File | Rows | Content | Source |
|---|---|---:|---|---|
| mag | `derived/mag_soy_department.csv` | 612 | Departmental soybean yield (kg/ha) and area (ha), campaigns 2007/08–2024/25 | MAG-DCEA historical series of 16 main crops, sheet SOJA |
| chirps | `derived/chirps_precipitation_dec_feb.csv` | 2,466 | Monthly precipitation (mm), December, January and February, 17 departments and Asunción, 1981–2026 | CHIRPS v3.0 monthly, area-weighted departmental means |
| modis | `derived/modis_ndvi_nov_jan.csv` | 1,404 | Monthly NDVI, November, December and January, 17 departments and Asunción, 2000–2026 | MOD13A3 v061 via AppEEARS, area-weighted departmental means over all quality-screened pixels (no cropland mask) |
| calendar | `derived/calendar_soy_zafra.csv` | 2 | Planting and harvest windows of the main (zafra) soybean crop | USDA FAS GAIN report PA2026-0002, p. 3 |

URLs, licenses and full citations are in `data/MANIFEST.csv`. Column meanings
are in `docs/column_dictionary.md`.

## How the derived files were made

Each derived file is a line-level selection from a larger long-format file
(`source_file`, `source_rows` and `source_sha256` in the manifest), built by
`code/prepare_inputs.R`:

- mag: departmental rows of soybean yield and area whose provenance is the
  selected workbook `1 - SERIEHISTORICA_16_principales.xlsx`, sheet SOJA;
- chirps: departmental precipitation, months 12, 1 and 2;
- modis: departmental NDVI, months 11, 12 and 1;
- calendar: soybean zafra rows.

Selected lines are copied byte for byte, except that a local directory prefix
is removed from the provenance columns. The four full source files (intermediate
long-format tables, named in `source_file` and fixed by `source_sha256`) are
not part of this repository, unlike the four derived files selected
from them, which are published; `prepare_inputs.R` only runs when given a directory that
holds them (`--source-dir=DIR` or `PAII_SOURCE_DIR`). It first checks that all
four source files exist and that their hashes match the manifest, then builds
and verifies every derived file in a staging directory (rows and hashes
against the manifest), and starts replacing the files in `data/derived/`
only if every check passed. A failure during the source check, the build or
the staging verification leaves `data/derived/` untouched. The final
replacement is file by file (a rename, or a copy if the rename fails) and is
not atomic: an interruption or an I/O error during that last step can leave
`data/derived/` with a mix of old and new files. In that case restore the
directory from git and check it against `data/MANIFEST.csv`.

The number of rows of the full MAG source file (21,924) is a manifest
constant. That intermediate file is the same file, with the same hash, as
the one of project 10, and was built from several MAG workbooks; the 612
rows of `data/derived/mag_soy_department.csv` come only from the selected
workbook, `1 - SERIEHISTORICA_16_principales.xlsx`. The manifest constant (`source_rows` of the `mag` row): the analysis reports it in
`row_accounting.csv` but cannot recompute it from `data/derived/`.

## MAG input: distributed or rebuilt

The MAG workbook is published on the Paraguayan open data portal
(datos.gov.py) and on the MAG website. As public information it may be
transformed and redistributed with attribution under article 38 and Annex II
of Decree 4064/2015, which regulates Law 5282/2014
(<https://informacionpublica.paraguay.gov.py/public/decreto_4064.pdf>,
<https://www.bacn.gov.py/leyes-paraguayas/3013/ley-n-5282-libre-acceso->);
cite the MAG–DCEA, state this licence and do not suggest official
endorsement. No dataset-specific record of the workbook was found on
datos.gov.py, which was under maintenance (see the manifest and
`DATA_SOURCES.md`). If
`data/derived/mag_soy_department.csv` is not distributed with a copy of this
repository, obtain it with

    Rscript data/download/mag.R --install

which downloads the workbook (optional package `readxl`), checks its SHA-256
against the expected vintage, parses sheet SOJA and writes the derived file
to a temporary file in `data/download/raw/`, in the same byte format as the
distributed file. It replaces `data/derived/mag_soy_department.csv` only if
the temporary file's SHA-256 matches `data/MANIFEST.csv` (the hash
`run_all.R` checks); otherwise it leaves the derived file untouched, keeps the
candidate in `data/download/raw/` and exits with status 1, and the candidate
should be compared by value before being adopted as a new vintage. The writer
reproduces the distributed file byte for byte when fed that file's own
contents (round trip checked for this release); a full rebuild from the
workbook has not been run. When this was written the portal returned a
maintenance page instead of the workbook, so this path has been tested only
on synthetic sheets.

## Audit path (not run by `run_all.R`)

`data/download/` holds scripts that rebuild the inputs from the original
publishers (MAG workbook, CHIRPS rasters with INE 2022 department
boundaries, MODIS GeoTIFFs from an AppEEARS request). They need optional
packages and network access; see `data/download/README.md`.
