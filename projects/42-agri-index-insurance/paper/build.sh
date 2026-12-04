#!/usr/bin/env bash
# Build the note and the slides from results/.
# Usage (from anywhere):  paper/build.sh [results_dir]
#   results_dir defaults to <repo>/results. Compilation logs go to $LOGDIR
#   (default: a fresh temporary directory) and auxiliary files are removed.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo="$(dirname "$here")"
results="${1:-$repo/results}"
logdir="${LOGDIR:-$(mktemp -d)}"
mkdir -p "$logdir"

Rscript --vanilla "$here/make_numbers.R" "$results"

build() {  # $1 = directory, $2 = basename
  ( cd "$1" && latexmk -pdf -interaction=nonstopmode -halt-on-error "$2.tex" > "$logdir/$2.latexmk.log" 2>&1 ) || {
    echo "LaTeX build of $2 failed; see $logdir/$2.latexmk.log and $1/$2.log" >&2; exit 1; }
  ( cd "$1" && latexmk -c "$2.tex" > /dev/null 2>&1 && rm -f "$2.bbl" "$2.nav" "$2.snm" "$2.vrb" )
}
build "$here" note
build "$repo/slides" slides
echo "Built $here/note.pdf and $repo/slides/slides.pdf (logs: $logdir)"
