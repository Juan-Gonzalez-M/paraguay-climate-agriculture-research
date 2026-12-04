#!/bin/sh
# Reproduce project 10 (soybean yield, drought and heat) from data/derived/.
# Usage: sh run_all.sh [output dir]   (default: results/_runs/<UTC timestamp>)
# Then:  python3 code/check_parity.py --release <output dir> results
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
OUT=${1:-$HERE/results/_runs/$(date -u +%Y%m%dT%H%M%SZ)}
D=$HERE/data/derived
mkdir -p "$OUT"
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 VECLIB_MAXIMUM_THREADS=1 R_MAX_VSIZE=768M
Rscript --version
python3 -I "$HERE/code/check_manifest.py" "$HERE"
step() { log=$1; shift; "$@" > "$log" 2>&1 || { echo "step failed, see $log" >&2; tail -20 "$log" >&2; exit 1; }; }
# Step 1. v3: estimation and leave-one-season-out validation.
step "$OUT/v3.log" Rscript --vanilla "$HERE/code/sequia_soja_v3.R" "$D/mag_soy_department.csv" "$D/spei3_department.csv" \
  "$D/era5land_department.csv" "$D/modis_ndvi_department.csv" "$OUT/v3"
# Step 2. v4: expanding-window validation (re-runs v3 itself and checks it against step 1).
step "$OUT/v4.log" Rscript --vanilla "$HERE/code/ventana_expansiva_v4.R" "$D/mag_soy_department.csv" "$D/spei3_department.csv" \
  "$D/era5land_department.csv" "$D/modis_ndvi_department.csv" "$OUT/v3" "$OUT/v4"
# Step 3. Release sensitivities (2026-11-29): pooled vs season fixed effects, season deletion, and the two
# objectives of the v4 comparison. Re-runs v3 in a temporary folder and stops unless it reproduces step 1.
step "$OUT/sensibilidad.log" Rscript --vanilla "$HERE/code/sensibilidad_campania.R" "$D/mag_soy_department.csv" "$D/spei3_department.csv" \
  "$D/era5land_department.csv" "$D/modis_ndvi_department.csv" "$OUT/v3" "$OUT/v4" "$OUT/sensibilidad"
# Step 3b. MAG common-factor transitions (2026-11-29): diagnostic of department ratios between consecutive
# seasons, and re-estimation of the headline model without yields from marked transitions (re-runs v3 in a
# temporary folder and stops unless it reproduces step 1). After the re-audit the second script also validates
# the diagnostic and re-runs it on the same MAG input, and writes the partial-allocation, area, joint and union
# sensitivities and the adjacent-season differences regression; since session 10 also the origin-season filter
# (asignacion_mag_origen.csv) and the differences without the marked pairs (mag_diferencias_exclusion.csv).
step "$OUT/asignacion_mag.log" Rscript --vanilla "$HERE/code/diagnostico_asignacion_mag.R" "$D/mag_soy_department.csv" "$OUT/sensibilidad"
step "$OUT/asignacion_mag_reestimacion.log" Rscript --vanilla "$HERE/code/sensibilidad_asignacion_mag.R" "$D/mag_soy_department.csv" \
  "$D/spei3_department.csv" "$D/era5land_department.csv" "$D/modis_ndvi_department.csv" "$OUT/v3" "$OUT/sensibilidad/mag_asignacion.csv" "$OUT/sensibilidad"
# Step 4. Computational re-implementation of the v4 comparison in Python (aggregate metrics).
step "$OUT/verify.log" python3 -I "$HERE/code/verify_independent.py" "$D" "$OUT/v4"
tail -3 "$OUT/verify.log"
# Step 5 (optional, never fatal). Note and slides (paper/build.sh), built from the published results/ and never
# from $OUT, so they do not depend on this run; it rewrites paper/numbers.tex, paper/figures/ and the two PDFs.
# Skipped without latexmk, pandas or matplotlib; a failure is reported and run_all.sh still exits 0.
if command -v latexmk > /dev/null 2>&1 && python3 -c 'import pandas, matplotlib' > /dev/null 2>&1; then
  if LOGDIR="$OUT/paper" bash "$HERE/paper/build.sh" > "$OUT/paper.log" 2>&1; then
    echo "paper: note and slides built from results/ (log: $OUT/paper.log)"
  else
    echo "paper: WARNING, build failed (results unaffected); see $OUT/paper.log" >&2
  fi
else
  echo "paper: skipped (needs latexmk, pandas and matplotlib)" >&2
fi
echo "outputs in $OUT"
