#!/usr/bin/env bash
# Runs the markdownlint action's image with the action's own entrypoint and arguments on a tree
# with a changelog at the root and one in a package directory, and checks that it lints every
# other Markdown file and no changelog.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT

action=${root}/.github/actions/markdownlint/action.yml
image=$(sed -n 's|^  image: docker://||p' "${action}")
entrypoint=$(sed -n 's|^  entrypoint: ||p' "${action}")
mapfile -t args < <(sed -n 's|^    - "\(.*\)"$|\1|p' "${action}")
failures=0

check() {
  local name=$1 expected=$2 got
  got=$(docker run --rm --network none --read-only --cap-drop ALL --security-opt no-new-privileges \
    --user "$(id -u):$(id -g)" --volume "${work}:/src:ro" --workdir /src \
    --entrypoint "${entrypoint}" "${image}" "${args[@]}" 2>&1 | cut -d ' ' -f 1 | sort | tr '\n' ' ') || true
  if [ "${got}" = "${expected}" ]; then
    echo "ok    ${name}"
  else
    echo "FAIL  ${name}: expected '${expected}', got '${got}'"
    failures=$((failures + 1))
  fi
}

mkdir -p "${work}/packages/a" "${work}/docs"
printf '# Changelog\n\n\n## 1.0.0\n' | tee "${work}/CHANGELOG.md" > "${work}/packages/a/CHANGELOG.md"
printf '# Title\n\nText.\n' > "${work}/README.md"
check "changelogs at any depth are not linted" ""

printf '# Title\n\n\nText.\n' | tee "${work}/docs/guide.md" > "${work}/packages/a/README.md"
check "other files are linted at any depth" "docs/guide.md:3 packages/a/README.md:3 "

[ "${failures}" -eq 0 ] || { echo "${failures} case(s) failed"; exit 1; }
