#!/usr/bin/env bash
# Runs the lockfiles action's script with a stub trivy, whose findings come from each checkout's
# .findings file, and checks which findings fail the job, that every scan gets the VEX files and
# which scans use the trivy server.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT

script=${root}/.github/actions/lockfiles/lockfiles.sh

# The stub logs its arguments, prints the checkout's findings for a template report and, with
# --exit-code 1, fails when there are any.
mkdir -p "${work}/bin"
cat > "${work}/bin/trivy" << 'EOF'
#!/bin/sh
echo "server=${TRIVY_SERVER:-none} $*" >> "${TRIVY_LOG}"
findings=$(cat .findings 2> /dev/null || true)
output="" exit_code=0
while [ "$#" -gt 0 ]; do
  case $1 in
    --output) output=$2; shift ;;
    --exit-code) exit_code=$2; shift ;;
  esac
  shift
done
if [ -n "${output}" ]; then
  printf '%s' "${findings}" > "${output}"
  exit 0
fi
echo "table: ${findings}"
if [ -n "${findings}" ] && [ "${exit_code}" = 1 ]; then
  exit 1
fi
EOF
cat > "${work}/bin/wget" << 'EOF'
#!/bin/sh
echo "wget $*" >> "${TRIVY_LOG}"
exit "${WGET_EXIT:-0}"
EOF
chmod +x "${work}/bin/trivy" "${work}/bin/wget"

failures=0

# checkout <name> <findings, one per line>
checkout() {
  rm -rf "${work:?}/$1"
  mkdir -p "${work}/$1"
  printf '%s' "$2" > "${work}/$1/.findings"
}

# check <name> <expected exit> <expected text in the output> <base checkout or "">
check() {
  local name=$1 expected=$2 text=$3 base=$4 got=0 output
  : > "${work}/trivy.log"
  output=$(PATH="${work}/bin:${PATH}" TRIVY_LOG="${work}/trivy.log" HEAD_DIR="${work}/head" \
    BASE_DIR="${base:+${work}/${base}}" sh "${script}" 2>&1) || got=$?
  if [ "${got}" = "${expected}" ] && grep -qF -- "${text}" <<< "${output}"; then
    echo "ok    ${name}"
  else
    echo "FAIL  ${name}: expected exit ${expected} and '${text}', got exit ${got}:"
    while IFS= read -r line; do echo "      ${line}"; done <<< "${output}"
    failures=$((failures + 1))
  fi
}

known='images/a/requirements.txt mcp CVE-1
'
added='images/b/requirements.txt mcp CVE-1
'

checkout head "${known}"
checkout base "${known}"
check "pull request with the base's findings" 0 "the base has all 1" base

checkout head "${known}${added}"
check "pull request adding a finding" 1 "::error::New in this pull request: images/b/requirements.txt mcp CVE-1" base

checkout head ""
check "pull request removing a finding" 0 "No findings." base

checkout head "${known}"
check "push with a finding" 1 "table: images/a/requirements.txt mcp CVE-1" ""

checkout head ""
check "push without findings" 0 "table:" ""

checkout head "${known}"
mkdir -p "${work}/head/.vex"
echo '{}' > "${work}/head/.vex/semgrep-mcp.json"
check "VEX file passed on" 0 "the base has all 1" base
if [ "$(grep -c -- "--vex ${work}/head/.vex/semgrep-mcp.json" "${work}/trivy.log")" = 3 ]; then
  echo "ok    VEX file passed to every scan, the base's included"
else
  echo "FAIL  VEX file not passed to every scan:"
  sed 's/^/      /' "${work}/trivy.log"
  failures=$((failures + 1))
fi

echo '{}' > "${work}/head/.vex/bad name.json"
check "VEX file name with a space" 1 "::error::VEX file .vex/bad name.json" base

rm -r "${work}/head/.vex"
address=http://trivy.test:4954

# scans <name> <expected server of all three scans>
scans() {
  if [ "$(grep -c "^server=$2 " "${work}/trivy.log")" = 3 ] &&
    [ "$(grep -c "^wget .*${address}/healthz$" "${work}/trivy.log")" = 1 ]; then
    echo "ok    $1"
  else
    echo "FAIL  $1:"
    sed 's/^/      /' "${work}/trivy.log"
    failures=$((failures + 1))
  fi
}

TRIVY_SERVER=${address} check "server that answers" 0 "Scanning with the trivy server." base
scans "every scan uses the server, checked once" "${address}"

TRIVY_SERVER=${address} WGET_EXIT=1 check "server that does not answer" 0 \
  "::warning::The trivy server does not answer" base
scans "every scan is standalone" none

if [ "${failures}" -gt 0 ]; then
  echo "${failures} failed"
  exit 1
fi
