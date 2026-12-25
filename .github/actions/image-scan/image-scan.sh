#!/bin/sh
# Scans the published image REF with trivy, straight from its registry, for fixable HIGH and
# CRITICAL findings that no .vex/*.json statement marks as not affected. POSIX sh: the trivy image
# has busybox and no bash.
set -eu

TRIVY_SERVER=$(sh "$(dirname "$0")/../trivy-server/trivy-server.sh")
export TRIVY_SERVER

set --
for file in .vex/*.json; do
  if [ -f "${file}" ]; then
    set -- "$@" --vex "${file}"
  fi
done
trivy image --image-src remote --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 \
  --skip-version-check --disable-telemetry --no-progress --show-suppressed "$@" "${REF}"
