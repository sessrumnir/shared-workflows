#!/usr/bin/env bash
# A container action needs its image as a literal, so lint.mk repeats the pins of lint.yml and its
# actions. Checks that every tool image has the same version and digest in both.
set -euo pipefail

cd "$(dirname "$0")/.."
failures=0

while read -r pin; do
  name=${pin%%:*}
  used=$(grep -rhoE "${name}:[^[:space:]]+" .github/actions/*/action.yml .github/workflows/lint.yml | sort -u || true)
  if [ "${used}" = "${pin}" ]; then
    echo "ok    ${name##*/}"
  else
    echo "FAIL  ${name##*/}: lint.mk pins ${pin}, lint.yml runs ${used:-nothing}"
    failures=$((failures + 1))
  fi
done < <(sed -n 's/^[A-Z_]* := \(ghcr.io\/.*@sha256:.*\)$/\1/p' lint.mk)

[ "${failures}" -eq 0 ] || { echo "${failures} case(s) failed"; exit 1; }
