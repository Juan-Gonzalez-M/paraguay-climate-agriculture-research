#!/bin/sh
# Single entry point for the repository; each project keeps its own pipeline.
# Usage: sh run_all.sh 10|42|43         run that project's full pipeline (see its README for requirements)
#        sh run_all.sh 10|42 --check    verification only, nothing rebuilt:
#          10: data/MANIFEST.csv by SHA-256 (src/check_manifest.py)
#          42: testthat tests (tests/testthat) on synthetic data; needs renv::restore() once
#          43: not applicable (derived data only)
set -eu
cd "$(dirname "$0")"
proj="${1:-}"; mode="${2:-}"
case "$mode" in ""|--check) ;; *) echo "unknown option: $mode" >&2; exit 2 ;; esac
case "$proj" in
  10) cd projects/10-soybean-drought-yield
      if [ "$mode" = "--check" ]; then python3 -I src/check_manifest.py .; else sh run_all.sh; fi ;;
  42) cd projects/42-agri-index-insurance
      if [ "$mode" = "--check" ]; then LANG=en_US.UTF-8 Rscript -e 'testthat::test_dir("tests/testthat", stop_on_failure = TRUE)'
      else Rscript --vanilla run_all.R; fi ;;
  43) cd projects/43-drought-low-river
      if [ "$mode" = "--check" ]; then echo "no check for 43"; else sh run_all.sh; fi ;;
  *) echo "usage: sh run_all.sh 10|42|43 [--check]" >&2; exit 2 ;;
esac
