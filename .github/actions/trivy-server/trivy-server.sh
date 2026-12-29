#!/bin/sh
# Prints the address in TRIVY_SERVER when that trivy server answers its health check. Otherwise
# prints nothing, which makes the scan standalone, with its own copy of the database: trivy itself
# has no such fallback, it retries and fails. Runs in the trivy image, so POSIX sh and busybox.
set -eu

server=${TRIVY_SERVER:-}
if [ -z "${server}" ]; then
  exit 0
fi
if wget -q -T 5 -O /dev/null "${server%/}/healthz"; then
  echo "Scanning with the trivy server." >&2
  printf '%s\n' "${server}"
else
  echo "::warning::The trivy server does not answer, so this scan runs standalone and downloads the database" >&2
fi
