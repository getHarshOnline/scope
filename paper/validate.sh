#!/usr/bin/env bash
# From MONAD's paper/validate.sh (https://github.com/getHarshOnline/MONAD).
# Validate a built paper. The selected master owns the inclusion tree.
set -euo pipefail

if [ -z "${MASTER:-}" ]; then
  repository_name=$(basename "$(cd .. && pwd)")
  if [ -f "${repository_name}.tex" ]; then
    MASTER="${repository_name}.tex"
  else
    shopt -s nullglob
    root_tex=(*.tex)
    shopt -u nullglob
    if [ "${#root_tex[@]}" -ne 1 ]; then
      echo "Cannot select a paper master: set MASTER=<file>.tex when the repository name does not identify one of multiple root .tex files."
      exit 1
    fi
    MASTER="${root_tex[0]}"
  fi
fi

if [ ! -f "$MASTER" ]; then
  echo "Paper master not found: $MASTER"
  exit 1
fi

NAME="${MASTER%.tex}"
LOG="${NAME}.log"

if [ ! -f "$LOG" ]; then
  echo "No build log found. Run 'make all' first."
  exit 1
fi

echo "=== Checking $NAME ==="
errors=0

# A final pass must resolve references, citations and page layout.
if grep -nE '^!|Warning:|^(Over|Under)full ' "$LOG"; then
  echo "FAIL: TeX reported errors, warnings or badly fitted boxes"
  errors=1
fi

# Byte escapes keep the forbidden characters out of the source itself.
forbidden=$'\xe2\x80\x94|\xc2\xa7'
if grep -rEn --include='*.tex' --include='*.bib' "$forbidden" .; then
  echo "FAIL: source contains an em dash or section sign"
  errors=1
elif (( $? > 1 )); then
  echo "FAIL: cannot scan TeX sources"
  errors=1
fi

# Never mistake a failed text extraction for a clean PDF.
marks=$'\xc2\xa7|\xe2\x96\xa0|\xe2\x96\xa1|\xe2\x88\x8e'
if [[ ! -s "$NAME.pdf" ]] || ! command -v pdftotext >/dev/null; then
  echo "FAIL: rendered checks need $NAME.pdf and pdftotext"
  errors=1
elif ! rendered=$(pdftotext "$NAME.pdf" -) || [[ -z "$rendered" ]]; then
  echo "FAIL: cannot read the rendered text"
  errors=1
elif grep -nE "$marks" <<< "$rendered"; then
  echo "FAIL: rendered page contains a section sign or proof mark"
  errors=1
fi

# ChkTeX follows input files recursively. A second list would count them twice.
if command -v chktex >/dev/null; then
  status=0
  warnings=$(chktex -q "$MASTER") || status=$?
  if (( status != 0 && status != 2 )); then
    echo "INFO: review ChkTeX diagnostics (status $status) with chktex -q $MASTER"
  else
    count=$(grep -c '^Warning' <<< "$warnings" || true)
    echo "INFO: $count advisory diagnostics. Review with chktex -q $MASTER"
  fi
else
  echo "INFO: chktex not found; TeX lint skipped"
fi

if (( errors )); then
  echo "VALIDATION FAILED"
  exit 1
fi
echo "VALIDATION PASSED"
