#!/bin/sh
# Rebuilds numbers, figures, note and slides of project 43 from data/derived/.
# Requires python3 with pandas and matplotlib, and latexmk with Beamer.
set -eu
cd "$(dirname "$0")"
bash paper/build.sh
