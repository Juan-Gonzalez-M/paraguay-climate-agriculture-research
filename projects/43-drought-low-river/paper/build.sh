#!/usr/bin/env bash
# Build the note and the slides. Usage: paper/build.sh   (no arguments)
# Step 1 regenerates numbers.tex, the tab_*.tex rows and the figures from ../data/derived.
# Logs go to $LOGDIR (default: a fresh temporary directory); LaTeX auxiliary files are removed.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo="$(dirname "$here")"
logdir="${LOGDIR:-$(mktemp -d)}"; mkdir -p "$logdir"; logdir="$(cd "$logdir" && pwd)"
if [ "$#" -ge 1 ]; then echo "paper/build.sh takes no arguments" >&2; exit 2; fi
python3 "$here/make_numbers.py" > "$logdir/make_numbers.log"; python3 "$here/make_figures.py" > "$logdir/make_figures.log"
build() {  # $1 = directory, $2 = basename
  ( cd "$1" && latexmk -pdf -interaction=nonstopmode -halt-on-error "$2.tex" > "$logdir/$2.latexmk.log" 2>&1 ) || {
    echo "LaTeX build of $2 failed; see $logdir/$2.latexmk.log" >&2; exit 1; }
  cp "$1/$2.log" "$logdir/$2.log"
  if grep -E "undefined|Undefined" "$1/$2.log" > /dev/null; then
    echo "Undefined references or citations in $2; see $logdir/$2.log" >&2; exit 1; fi
  ( cd "$1" && latexmk -c "$2.tex" > /dev/null 2>&1 && rm -f "$2.bbl" "$2.nav" "$2.snm" "$2.vrb" )
}
build "$here" note
build "$repo/slides" slides
echo "Built $here/note.pdf and $repo/slides/slides.pdf (logs: $logdir)"
