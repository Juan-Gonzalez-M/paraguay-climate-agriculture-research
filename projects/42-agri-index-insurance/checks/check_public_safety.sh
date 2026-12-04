#!/usr/bin/env bash
# Pre-publication safety check. Exits 1 if any finding is reported, 0 otherwise.
# Usage: bash checks/check_public_safety.sh [REPO_ROOT]
#
# Searches every file except those under .git/ and renv/library/ for:
#   - local paths: any path under the macOS or Linux home-directory roots
#     (whatever user name follows), macOS temporary folders, and absolute
#     macOS Library paths outside the standard R framework (home-relative ~
#     paths, which hold no user name, pass);
#   - e-mail addresses other than the public GitHub no-reply address and the
#     author's contact address (exact match);
#   - secrecy or draft markers (English and Spanish);
#   - maintainer-specific patterns kept outside the repository (PAII_PRIVATE_PATTERNS);
#   - system and editor residue files, logs and Python caches;
#   - author fields (other than the public author names) and local paths in
#     PNG/PDF metadata (decoded by checks/pdf_png_metadata.py; exiftool,
#     mdls and strings are also used when available);
#   - files larger than 5 MB.
# The patterns below are assembled from fragments so that this script does not
# match itself.
set -u
root="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
cd "$root" || exit 2
fail=0
report() { printf 'FINDING [%s] %s\n' "$1" "$2"; fail=1; }

allowed_email="190649543+Juan-Gonzalez-M@users.noreply.github.com"
allowed_author="Juan Gonzalez M"
allowed_author_full="Juan Manuel Gonzalez Masulli"  # without accent (Juan, 2026-11-29); the accented form is not accepted
# The author's public contact address shown on the title pages (Juan, 2026-11-29).
# Exact, anchored match only (optionally after a grep line-number prefix); no generic pattern.
allowed_email_contact_re="^([0-9]+:)?96\\.g\\.juan@gmail\\.com$"
# Any path under the home-directory roots fails, whatever user name follows.
p_paths="/Use""rs/|/ho""me/|~""/(Proj|Proy|Doc|Desk|Down|Drop|OneD|Google)|/priv""ate/var/|/var/fold""ers/"
# Absolute Library paths fail unless they are inside the standard R framework
# (the BLAS/LAPACK lines of results/tables/session_info.txt) or home-relative
# (the renv cache default in renv/activate.R); neither holds a user name.
p_lib="~?/Libr""ary/[^[:space:]\"',;)]*"
p_lib_ok="^[0-9]+:(~/Libr""ary/|/Libr""ary/Frameworks/R\\.framework/)"
p_conf="confid""encial|inter""no|reser""vado|borr""ador|inter""nal|confid""ential"
# Maintainer-specific patterns (names of private folders, projects or tools)
# are not stored in this repository. If PAII_PRIVATE_PATTERNS names a file,
# each non-empty line of it is an extended regular expression that must not
# match anywhere.
p_agents="x^y"  # matches nothing
if [ -n "${PAII_PRIVATE_PATTERNS:-}" ]; then
  [ -r "$PAII_PRIVATE_PATTERNS" ] || { echo "PAII_PRIVATE_PATTERNS is not readable" >&2; exit 2; }
  p_agents=$(grep -v '^[[:space:]]*$' "$PAII_PRIVATE_PATTERNS" | paste -sd '|' -)
fi
p_email="[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}"

# File list (NUL-separated), excluding .git and renv/library only.
list_files() {
  find . \( -path ./.git -o -path ./renv/library \) -prune -o -type f -print0
}

# 1. Text content.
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

# 2. Residue files and directories.
while IFS= read -r -d '' f; do
  report "residue file" "$f"
done < <(find . \( -path ./.git -o -path ./renv/library \) -prune -o \
  \( -name '._*' -o -name '.DS_Store' -o -name '.Rhistory' -o -name '*.log' -o -name '__pycache__' \) -print0)

# 3. PNG/PDF metadata.
meta_dump() {
  if command -v python3 >/dev/null 2>&1; then
    python3 -I checks/pdf_png_metadata.py "$1" 2>&1
  fi
  if command -v exiftool >/dev/null 2>&1; then
    exiftool -a -G1 "$1" 2>/dev/null
  elif command -v mdls >/dev/null 2>&1; then
    mdls -name kMDItemWhereFroms -name kMDItemTitle "$1" 2>/dev/null
  fi
  strings -a "$1" 2>/dev/null | grep -aiE "author|creator|producer|filename|/Use""rs/|xmp" | head -200
}
while IFS= read -r -d '' f; do
  m=$(meta_dump "$f")
  hits=$(printf '%s\n' "$m" | grep -aiE "$p_paths|$p_conf|$p_agents" | head -5)
  [ -n "$hits" ] && report "image/PDF metadata" "$f: $hits"
  hits=$(printf '%s\n' "$m" | grep -aoE "$p_email" | grep -vF "$allowed_email" | grep -vE "$allowed_email_contact_re" | head -3)
  [ -n "$hits" ] && report "image/PDF metadata e-mail" "$f: $hits"
  # Author fields must be empty or one of the two public author names.
  if command -v python3 >/dev/null 2>&1; then
    hits=$(python3 -I checks/pdf_png_metadata.py "$f" 2>&1 | awk -F '\t' -v ok="$allowed_author" -v ok2="$allowed_author_full" \
      'tolower($2) ~ /^(author|artist|xmp:dc:creator)$/ && $3 != "" && $3 != ok && $3 != ok2' | head -3)
  else
    hits=$(printf '%s\n' "$m" | grep -aiE "/Author *\([^)]|dc:creator" | grep -vF -e "$allowed_author" -e "$allowed_author_full" | head -3)
  fi
  [ -n "$hits" ] && report "image/PDF author metadata" "$f: $hits"
  if command -v exiftool >/dev/null 2>&1; then
    hits=$(exiftool -s -Author -Artist "$f" 2>/dev/null | grep -vF -e "$allowed_author" -e "$allowed_author_full" | head -3)
    [ -n "$hits" ] && report "image/PDF author metadata (exiftool)" "$f: $hits"
  fi
done < <(find . \( -path ./.git -o -path ./renv/library \) -prune -o -type f \( -iname '*.png' -o -iname '*.pdf' \) -print0)

# 4. Large files.
while IFS= read -r -d '' f; do
  report "file larger than 5 MB" "$f"
done < <(find . \( -path ./.git -o -path ./renv/library \) -prune -o -type f -size +5M -print0)

if [ "$fail" -ne 0 ]; then
  echo "check_public_safety: FAIL"
  exit 1
fi
echo "check_public_safety: PASS"
exit 0
