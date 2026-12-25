#!/bin/sh
# Scans the lockfiles in HEAD_DIR with trivy for fixable HIGH and CRITICAL vulnerabilities and
# prints every finding. With BASE_DIR, a checkout of the pull request's base, it fails only on the
# findings the base does not have (same file, package and vulnerability); without it, on any
# finding. OpenVEX statements in HEAD_DIR/.vex/*.json mark findings as not affected in both
# checkouts. POSIX sh: the trivy image has busybox and no bash.
set -eu

head=$(cd "${HEAD_DIR}" && pwd)
base=""
if [ -n "${BASE_DIR:-}" ]; then
  base=$(cd "${BASE_DIR}" && pwd)
fi

# Once for all scans, so that head and base are compared with the same database.
TRIVY_SERVER=$(sh "$(dirname "$0")/../trivy-server/trivy-server.sh")
export TRIVY_SERVER

# The VEX paths become separate words, so they may hold only these characters.
vex=""
for file in "${head}"/.vex/*.json; do
  if [ ! -e "${file}" ]; then
    continue
  fi
  case ${file} in
    *[!A-Za-z0-9._/-]*)
      echo "::error::VEX file ${file#"${head}"/} may only use letters, digits, '.', '_', '-' and '/'"
      exit 1
      ;;
  esac
  vex="${vex} --vex ${file}"
done

scan() {
  dir=$1
  shift
  # shellcheck disable=SC2086 # vex holds whole words, checked above
  (cd "${dir}" && trivy filesystem --scanners vuln --severity HIGH,CRITICAL --ignore-unfixed \
    --skip-java-db-update --skip-version-check --disable-telemetry --no-progress ${vex} "$@" .)
}

if [ -z "${base}" ]; then
  scan "${head}" --show-suppressed --exit-code 1
  exit 0
fi

work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT
# One line per finding. The version is left out, so a bump that keeps a known vulnerability adds
# nothing new.
# shellcheck disable=SC2016 # a Go template for trivy, not a shell expression
template='{{- range . }}{{- $target := .Target }}{{- range .Vulnerabilities }}{{ $target }} {{ .PkgName }} {{ .VulnerabilityID }}{{ "\n" }}{{- end }}{{- end }}'

scan "${head}" --show-suppressed
scan "${head}" --quiet --format template --template "${template}" --output "${work}/head"
scan "${base}" --quiet --format template --template "${template}" --output "${work}/base"
sort -u "${work}/head" > "${work}/head.sorted"
sort -u "${work}/base" > "${work}/base.sorted"
comm -13 "${work}/base.sorted" "${work}/head.sorted" > "${work}/new"

if [ -s "${work}/new" ]; then
  while IFS= read -r finding; do
    echo "::error::New in this pull request: ${finding}"
  done < "${work}/new"
  exit 1
fi
known=$(wc -l < "${work}/head.sorted" | tr -d ' ')
if [ "${known}" -eq 0 ]; then
  echo "No findings."
else
  echo "No new finding: the base has all ${known} listed above."
fi
