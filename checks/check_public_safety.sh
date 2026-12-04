#!/usr/bin/env bash
# Pre-publication safety check for the whole repository. Exits 1 if any finding
# is reported, 0 otherwise.
# Usage: bash checks/check_public_safety.sh [REPO_ROOT]
#
# Part A applies the rules of the project 42 check
# (projects/42-agri-index-insurance/checks/check_public_safety.sh), unchanged,
# to every file git would publish from the repository (tracked files plus
# untracked files that .gitignore does not exclude):
#   - local paths: any path under the macOS or Linux home-directory roots
#     (whatever user name follows), macOS temporary folders, and absolute
#     macOS Library paths outside the standard R framework (home-relative ~
#     paths, which hold no user name, pass);
#   - e-mail addresses other than the public GitHub no-reply address and the
#     author's contact address (exact match);
#   - secrecy or draft markers (English and Spanish);
#   - maintainer-specific patterns kept outside the repository
#     (PAII_PRIVATE_PATTERNS, as in the project 42 check);
#   - system and editor residue files, logs and Python caches;
#   - author fields (other than the public author names) and local paths in
#     PNG/PDF metadata (decoded by the project 42 helper
#     checks/pdf_png_metadata.py; exiftool, mdls and strings are also used
#     when available);
#   - files larger than 5 MB, except the one exact path named in A4
#     (projects/10-soybean-drought-yield/data/derived/era5land_department.csv),
#     which may not exceed 10 MB.
# Part B runs the project 42 check itself on its folder. That check scans every
# file there (ignored or not, except renv/library), so it is stricter than
# part A for that folder; neither part relaxes the other.
# The patterns below are assembled from fragments so that this script does not
# match itself.
set -u
root="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
cd "$root" || exit 2
command -v git >/dev/null 2>&1 && git rev-parse --is-inside-work-tree >/dev/null 2>&1 \
  || { echo "check_public_safety: needs git and a git work tree" >&2; exit 2; }
p42="projects/42-agri-index-insurance"
meta_helper="$p42/checks/pdf_png_metadata.py"
[ -r "$meta_helper" ] || { echo "check_public_safety: missing $meta_helper" >&2; exit 2; }
fail=0
report() { printf 'FINDING [%s] %s\n' "$1" "$2"; fail=1; }

allowed_email="190649543+Juan-Gonzalez-M@users.noreply.github.com"
allowed_author="Juan Gonzalez M"
allowed_author_full="Juan Manuel Gonzalez Masulli"  # without accent (Juan, 2026-11-29); the accented form is not accepted
# The author's public contact address shown on the title pages (Juan, 2026-11-29).
# Exact, anchored match only (optionally after a grep line-number prefix); no generic pattern.
allowed_email_contact_re="^([0-9]+:)?96\\.g\\.juan@gmail\\.com$"
p_paths="/Use""rs/|/ho""me/|~""/(Proj|Proy|Doc|Desk|Down|Drop|OneD|Google)|/priv""ate/var/|/var/fold""ers/"
p_lib="~?/Libr""ary/[^[:space:]\"',;)]*"
p_lib_ok="^[0-9]+:(~/Libr""ary/|/Libr""ary/Frameworks/R\\.framework/)"
p_conf="confid""encial|inter""no|reser""vado|borr""ador|inter""nal|confid""ential"
p_agents="x^y"  # matches nothing
if [ -n "${PAII_PRIVATE_PATTERNS:-}" ]; then
  [ -r "$PAII_PRIVATE_PATTERNS" ] || { echo "PAII_PRIVATE_PATTERNS is not readable" >&2; exit 2; }
  p_agents=$(grep -v '^[[:space:]]*$' "$PAII_PRIVATE_PATTERNS" | paste -sd '|' -)
fi
p_email="[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}"

# Files git would publish (NUL-separated, existing regular files only).
list_files() {
  git ls-files -z --cached --others --exclude-standard | while IFS= read -r -d '' f; do
    [ -f "$f" ] && printf '%s\0' "$f"
  done
}

# A1. Text content.
while IFS= read -r -d '' f; do
  if grep -Iq . "$f" 2>/dev/null; then
    hits=$(grep -nIiE "$p_paths" "$f" 2>/dev/null | head -5)
    [ -n "$hits" ] && report "path/private marker" "$f: $hits"
    hits=$(grep -noIE "$p_lib" "$f" 2>/dev/null | grep -vE "$p_lib_ok" | head -5)
    [ -n "$hits" ] && report "non-framework /Library path" "$f: $hits"
    hits=$(grep -nIiE "$p_conf" "$f" 2>/dev/null | head -5)
    [ -n "$hits" ] && report "secrecy/draft marker" "$f: $hits"
    hits=$(grep -nIiE "$p_agents" "$f" 2>/dev/null | head -5)
    [ -n "$hits" ] && report "maintainer-specific pattern" "$f: $hits"
    hits=$(grep -noIE "$p_email" "$f" 2>/dev/null | grep -vF "$allowed_email" | grep -vE "$allowed_email_contact_re" | head -5)
    [ -n "$hits" ] && report "e-mail" "$f: $hits"
  fi
done < <(list_files)

# A2. Residue files (by name, among the files git would publish).
while IFS= read -r -d '' f; do
  case "$(basename "$f")" in
    ._*|.DS_Store|.Rhistory|*.log) report "residue file" "$f" ;;
  esac
  case "/$f/" in */__pycache__/*) report "residue file" "$f" ;; esac
done < <(list_files)

# A3. PNG/PDF metadata.
meta_dump() {
  if command -v python3 >/dev/null 2>&1; then
    python3 -I "$meta_helper" "$1" 2>&1
  fi
  if command -v exiftool >/dev/null 2>&1; then
    exiftool -a -G1 "$1" 2>/dev/null
  elif command -v mdls >/dev/null 2>&1; then
    mdls -name kMDItemWhereFroms -name kMDItemTitle "$1" 2>/dev/null
  fi
  strings -a "$1" 2>/dev/null | grep -aiE "author|creator|producer|filename|/Use""rs/|xmp" | head -200
}
while IFS= read -r -d '' f; do
  case "$f" in *.[Pp][Nn][Gg]|*.[Pp][Dd][Ff]) ;; *) continue ;; esac
  m=$(meta_dump "$f")
  hits=$(printf '%s\n' "$m" | grep -aiE "$p_paths|$p_conf|$p_agents" | head -5)
  [ -n "$hits" ] && report "image/PDF metadata" "$f: $hits"
  hits=$(printf '%s\n' "$m" | grep -aoE "$p_email" | grep -vF "$allowed_email" | grep -vE "$allowed_email_contact_re" | head -3)
  [ -n "$hits" ] && report "image/PDF metadata e-mail" "$f: $hits"
  if command -v python3 >/dev/null 2>&1; then
    hits=$(python3 -I "$meta_helper" "$f" 2>&1 | awk -F '\t' -v ok="$allowed_author" -v ok2="$allowed_author_full" \
      'tolower($2) ~ /^(author|artist|xmp:dc:creator)$/ && $3 != "" && $3 != ok && $3 != ok2' | head -3)
  else
    hits=$(printf '%s\n' "$m" | grep -aiE "/Author *\([^)]|dc:creator" | grep -vF -e "$allowed_author" -e "$allowed_author_full" | head -3)
  fi
  [ -n "$hits" ] && report "image/PDF author metadata" "$f: $hits"
  if command -v exiftool >/dev/null 2>&1; then
    hits=$(exiftool -s -Author -Artist "$f" 2>/dev/null | grep -vF -e "$allowed_author" -e "$allowed_author_full" | head -3)
    [ -n "$hits" ] && report "image/PDF author metadata (exiftool)" "$f: $hits"
  fi
done < <(list_files)

# A4. Large files.
# Single size exception, for this exact path only; it may not exceed 10 MB.
# Excepción aprobada por Juan, 2026-11-29.
size_exception_path="projects/10-soybean-drought-yield/data/derived/era5land_department.csv"
size_exception_max_bytes=10485760
while IFS= read -r -d '' f; do
  if [ "$f" = "$size_exception_path" ]; then
    sz=$(wc -c < "$f" | tr -d '[:space:]')
    [ "$sz" -gt "$size_exception_max_bytes" ] && report "file larger than 10 MB (size exception cap)" "$f"
    continue
  fi
  [ -n "$(find "$f" -prune -size +5M 2>/dev/null)" ] && report "file larger than 5 MB" "$f"
done < <(list_files)

# B. Project 42 check on its own folder (unchanged script).
echo "--- project 42 check ($p42) ---"
if ! bash "$p42/checks/check_public_safety.sh" "$root/$p42"; then
  report "project 42 check" "$p42/checks/check_public_safety.sh failed (see above)"
fi

if [ "$fail" -ne 0 ]; then
  echo "check_public_safety (repository): FAIL"
  exit 1
fi
echo "check_public_safety (repository): PASS"
exit 0
