#!/usr/bin/env bash
# Runs templates/shared.mk in a caller's tree against a file:// mirror: the first run downloads
# lint.mk, later ones need no source, and a failed download or an unclear pin stops make.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT
failures=0
commit=$(printf 'a%.0s' {1..40})
other=$(printf 'b%.0s' {1..40})

run() {
  env -u XDG_CACHE_HOME HOME="${work}/home" GITHUB_RAW_MIRROR="$1" make --directory "${work}/repo" show 2>&1 || true
}

check() {
  local name=$1 expected=$2 got=$3
  if [[ ${got} == *"${expected}"* ]]; then
    echo "ok    ${name}"
  else
    echo "FAIL  ${name}: expected '${expected}', got '${got}'"
    failures=$((failures + 1))
  fi
}

pin() {
  printf '    uses: sessrumnir/shared-workflows/.github/workflows/%s # v1\n' "$@" > "${work}/repo/.github/workflows/ci.yml"
}

mkdir -p "${work}/repo/.github/workflows" "${work}/home" "${work}/mirror/sessrumnir/shared-workflows/${commit}"
cp "${root}/templates/shared.mk" "${work}/repo/"
cat > "${work}/repo/makefile" << 'EOF'
include shared.mk
show:
	@echo $(TOOL)
EOF
echo 'TOOL := the shared tool' > "${work}/mirror/sessrumnir/shared-workflows/${commit}/lint.mk"

pin "lint.yml@${commit}" "image-build.yml@${commit}"
check "a failed download stops make" "Cannot download lint.mk of shared-workflows ${commit}" "$(run "file://${work}/nowhere/")"
check "the first run downloads" "the shared tool" "$(run "file://${work}/mirror/")"
check "a cached file needs no source" "the shared tool" "$(run "file://${work}/nowhere/")"
pin "lint.yml@${commit}" "image-build.yml@${other}"
check "two commits are refused" "must pin exactly one commit" "$(run "file://${work}/mirror/")"
pin "lint.yml@main"
check "a branch is refused" "must pin exactly one commit" "$(run "file://${work}/mirror/")"

[ "${failures}" -eq 0 ] || { echo "${failures} case(s) failed"; exit 1; }
