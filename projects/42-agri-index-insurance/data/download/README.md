# Rebuilding the inputs from the publishers

These scripts are an audit path: they are not run by `run_all.R`, they need
network access and optional R packages, and their outputs go to
`data/download/raw/` (not versioned). Only `mag.R --install` writes to
`data/derived/`, and only the MAG file. Run them from the project root.

Optional packages (install them in the project library, e.g. with
`renv::install()`): `readxl` for MAG; `terra`, `exactextractr` and `sf` for
CHIRPS and MODIS. They are not recorded in `renv.lock`, which pins only what
the analysis and the tests need.

## MAG soybean yield and area: `mag.R`

    Rscript data/download/mag.R              # download, parse, compare by value
    Rscript data/download/mag.R --install    # also write data/derived/mag_soy_department.csv,
                                             # only if its SHA-256 matches data/MANIFEST.csv
    Rscript data/download/mag.R --file=PATH  # use a workbook obtained otherwise

Source: `https://www.datos.gov.py/sites/default/files/1%20-%20SERIEHISTORICA_16_principales.xlsx`,
expected SHA-256 `003f432d42b530f780f21e6b38bde9ff0b5f3da5a962707ea1c803bea2f9bc17`.
A different hash stops the script (a different vintage, or an error page from
the portal). The parser function `parse_mag_matrix()` is tested on synthetic
sheets in `tests/testthat/test-mag_parser.R`.

## CHIRPS precipitation: `chirps.R`

    Rscript data/download/chirps.R [--from=1981] [--to=2026] [--compare]

Downloads `chirps-v3.0.YYYY.MM.tif` for December, January and February from
`https://data.chc.ucsb.edu/products/CHIRPS/v3.0/monthly/latam/tifs/` and the
INE 2022 department boundaries
(`https://www.datos.gov.py/sites/default/files/DEPARTAMENTOS_PY_CNPV2022.geojson`,
SHA-256 `43ef72cc53f471f8852e3efd79ff9b0e859aff4ae5c568c38ca058de44153846`),
and computes area-weighted departmental means. The hashes of the rasters used
are written to `raw/chirps_sha256.csv`. CHIRPS may be reprocessed by its
producer, so a rebuild can differ from the distributed vintage; `--compare`
reports the differences.

## MODIS NDVI: `modis.R` and the AppEEARS request

MOD13A3 v061 is distributed by the NASA LP DAAC. The departmental series were
obtained through AppEEARS (`https://appeears.earthdatacloud.nasa.gov/`), which
requires a free NASA Earthdata login. To reproduce the request:

1. Create an Earthdata account and sign in to AppEEARS.
2. Submit an **Area Sample** request with the department boundary file above
   (or the national outline) as the area of interest.
3. Product `MOD13A3.061` (Terra Vegetation Indices, monthly, 1 km); layers
   `_1_km_monthly_NDVI` and `_1_km_monthly_pixel_reliability`.
4. Dates: 2000-11-01 to the latest available month; output format GeoTIFF,
   projection geographic (WGS84).
5. Download the bundle when the request completes.

Then aggregate:

    Rscript data/download/modis.R --dir=PATH_TO_GEOTIFFS [--compare]

NDVI is scaled by 1e-4, the fill value -3000 is set to missing, pixels with
reliability other than 0 (good) or 1 (marginal) are masked, and departmental
means are weighted by covered area.

## Calendar

The soybean calendar comes from the USDA FAS GAIN report *Oilseeds and
Products Annual, Paraguay* (PA2026-0002), page 3, quoted verbatim in
`data/derived/calendar_soy_zafra.csv`. It is a two-row transcription; no
script is provided.

## Status

When these scripts were written, the open data portal returned a maintenance
page for both the MAG workbook and the boundary file, so `mag.R` and the
departmental aggregation of `chirps.R` and `modis.R` have not been run end to
end in this repository. The raster download and the area-weighted extraction
were checked on one CHIRPS month with a synthetic polygon.
