#!/usr/bin/env bash
# Runs the image-test and image-scan actions' scripts with a fake docker, trivy and wget on PATH
# that record their calls, and checks which scans use the trivy server.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT

mkdir -p "${work}/bin" "${work}/temp" "${work}/repo/image" "${work}/repo/.vex"
cat > "${work}/bin/trivy" << 'FAKE'
#!/bin/sh
echo "trivy server=${TRIVY_SERVER:-none} $*" >> "${CALLS}"
exit "${TRIVY_EXIT:-0}"
FAKE
cat > "${work}/bin/wget" << 'FAKE'
#!/bin/sh
echo "wget $*" >> "${CALLS}"
exit "${WGET_EXIT:-0}"
FAKE
# Runs what a real one would run in the trivy image: the script on stdin, or trivy without the
# caller's TRIVY_SERVER.
cat > "${work}/bin/docker" << 'FAKE'
#!/usr/bin/env bash
set -euo pipefail
if [ "$1" != run ]; then
  exit 0
fi
args=("$@")
for i in "${!args[@]}"; do
  if [ "${args[i]}" = trivy-image ]; then
    if [[ " ${args[*]:0:i} " = *" --entrypoint sh "* ]]; then
      exec sh "${args[@]:i+1}"
    fi
    exec env --unset=TRIVY_SERVER trivy "${args[@]:i+1}"
  fi
done
FAKE
printf '#!/bin/sh\necho version=1.2\n' > "${work}/repo/image/test.sh"
chmod +x "${work}/bin/docker" "${work}/bin/trivy" "${work}/bin/wget" "${work}/repo/image/test.sh"
touch "${work}/repo/image/Containerfile"
echo '{}' > "${work}/repo/.vex/a.json"
cd "${work}/repo"

address=http://trivy.test:4954
failures=0

# run <action> <server> <wget's exit> <trivy's exit>; prints the script's exit code
run() {
  local got=0
  : > "${work}/calls"
  PATH="${work}/bin:${PATH}" CALLS=${work}/calls TRIVY_SERVER=$2 WGET_EXIT=$3 TRIVY_EXIT=$4 \
    DIRECTORY=image REF=ghcr.io/sessrumnir/crane TARBALL=${work}/image.tar OUTPUT=${work}/output \
    HADOLINT=hadolint-image TRIVY=trivy-image TOKEN=t ACTOR=a RUNNER_TEMP=${work}/temp \
    bash "${root}/.github/actions/$1/$1.sh" > "${work}/log" 2>&1 || got=$?
  echo "${got}"
}

check() {
  local name=$1 expected=$2 got=$3
  if [ "${got}" = "${expected}" ]; then
    echo "ok    ${name}"
  else
    echo "FAIL  ${name}:"
    diff <(echo "${expected}") <(echo "${got}") || true
    failures=$((failures + 1))
  fi
}

health="wget -q -T 5 -O /dev/null ${address}/healthz"
common="image --cache-dir /cache --input /image.tar --skip-version-check --disable-telemetry"
scan="trivy server=none ${common} --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 --no-progress --show-suppressed --server"
sbom="trivy server=none ${common} --format spdx-json --quiet"

check "image-test: passes" 0 "$(run image-test "${address}" 0 0)"
check "image-test: scans with the server, the SBOM without" "${health}
${scan} ${address} --vex .vex/a.json
${sbom}" "$(cat "${work}/calls")"

check "image-test: passes without the server" 0 "$(run image-test "${address}" 1 0)"
check "image-test: scans standalone when the server does not answer" "${health}
${scan}  --vex .vex/a.json
${sbom}" "$(cat "${work}/calls")"
check "image-test: warns" 1 "$(grep -c '^::warning::The trivy server does not answer' "${work}/log")"

check "image-test: passes with no server set" 0 "$(run image-test "" 0 0)"
check "image-test: asks no server when none is set" "${scan}  --vex .vex/a.json
${sbom}" "$(cat "${work}/calls")"

check "image-test: fails with the scan" 1 "$(run image-test "${address}" 0 1)"

remote="image --image-src remote --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 --skip-version-check --disable-telemetry --no-progress --show-suppressed --vex .vex/a.json ghcr.io/sessrumnir/crane"

check "image-scan: passes" 0 "$(run image-scan "${address}" 0 0)"
check "image-scan: scans with the server" "${health}
trivy server=${address} ${remote}" "$(cat "${work}/calls")"

check "image-scan: passes without the server" 0 "$(run image-scan "${address}" 1 0)"
check "image-scan: scans standalone when the server does not answer" "${health}
trivy server=none ${remote}" "$(cat "${work}/calls")"

check "image-scan: passes with no server set" 0 "$(run image-scan "" 0 0)"
check "image-scan: asks no server when none is set" "trivy server=none ${remote}" "$(cat "${work}/calls")"

check "image-scan: fails with the scan" 1 "$(run image-scan "${address}" 0 1)"

[ "${failures}" -eq 0 ] || { echo "${failures} case(s) failed"; exit 1; }
