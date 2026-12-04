#!/usr/bin/env bash
# Build the note and the slides of project 10 from the published results/ (v3, v4, sensibilidad).
# Usage (from anywhere):  paper/build.sh
#   Reads results/ and never results/_runs/, which git does not track, so it works from a clean clone.
#   Every number in note.tex and slides.tex is a macro written by make_numbers.py; every figure is drawn
#   by make_figures.py. Compilation logs go to $LOGDIR (default: a fresh temporary directory); auxiliary
#   files are removed. Needs Python 3 with pandas and matplotlib, latexmk and a TeX distribution with Beamer.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
proj="$(dirname "$here")"
logdir="${LOGDIR:-$(mktemp -d)}"
mkdir -p "$logdir"
logdir="$(cd "$logdir" && pwd)"

if [ "$#" -ge 1 ]; then echo "paper/build.sh takes no arguments (it builds from results/)" >&2; exit 2; fi
python3 "$here/make_numbers.py" "$proj/results"
python3 "$here/make_figures.py" "$proj/results" 2> "$logdir/make_figures.err" || {
  cat "$logdir/make_figures.err" >&2; exit 1; }

build() {  # $1 = directory, $2 = basename
  ( cd "$1" && latexmk -pdf -interaction=nonstopmode -halt-on-error "$2.tex" > "$logdir/$2.latexmk.log" 2>&1 ) || {
    echo "LaTeX build of $2 failed; see $logdir/$2.latexmk.log and $1/$2.log" >&2; exit 1; }
  cp "$1/$2.log" "$logdir/$2.log"
  if grep -E "undefined|Undefined" "$1/$2.log" > /dev/null; then
    echo "Undefined references or control sequences in $2; see $logdir/$2.log" >&2; exit 1; fi
  ( cd "$1" && latexmk -c "$2.tex" > /dev/null 2>&1 && rm -f "$2.bbl" "$2.nav" "$2.snm" "$2.vrb" )
}
build "$here" note
build "$proj/slides" slides
echo "Built $here/note.pdf and $proj/slides/slides.pdf (logs: $logdir)"
