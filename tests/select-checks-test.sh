#!/usr/bin/env bash
# Runs the select-checks action's script against a scratch repository and checks the mode and
# scenarios it picks for each kind of change.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT

script=${root}/.github/actions/select-checks/select-checks.sh

repo=${work}/repo
git init -q -b main "${repo}"
for scenario in default frr kea_dhcp kea_dhcp_container; do
  mkdir -p "${repo}/extensions/molecule/${scenario}"
  echo --- > "${repo}/extensions/molecule/${scenario}/molecule.yml"
done
git -C "${repo}" add -A
git -C "${repo}" -c user.name=t -c user.email=t@example.com commit -q -m base
base=$(git -C "${repo}" rev-parse HEAD)
scenarios='["default","frr","kea_dhcp","kea_dhcp_container"]'
failures=0

commit() {
  git -C "${repo}" add -A
  git -C "${repo}" -c user.name=t -c user.email=t@example.com commit -q -m "$1"
}

# Runs the script on the commits pr_base and pr_head and compares its last line.
expect() {
  local name=$1 expected=$2 mode=$3 draft=$4 ref=$5 pr_base=$6 pr_head=$7 got
  got=$(cd "${repo}" && MODE=${mode} DRAFT=${draft} HEAD_REF=${ref} BASE=${pr_base} \
    HEAD=${pr_head} SCENARIOS=${scenarios} GITHUB_OUTPUT=/dev/null \
    bash "${script}" 2>&1 | tail -n 1) || true
  if [ "${got}" = "${expected}" ]; then
    echo "ok    ${name}"
  else
    echo "FAIL  ${name}: expected '${expected}', got '${got}'"
    failures=$((failures + 1))
  fi
}

check() {
  local name=$1 expected=$2 mode=$3 draft=$4 ref=$5
  shift 5
  git -C "${repo}" checkout -q -B change "${base}"
  for file in "$@"; do
    mkdir -p "${repo}/$(dirname "${file}")"
    echo change >> "${repo}/${file}"
  done
  if [ "$#" -gt 0 ]; then
    commit change
  fi
  local pr_base=${base} pr_head
  pr_head=$(git -C "${repo}" rev-parse HEAD)
  if [ "${ref}" = push ]; then
    pr_base='' pr_head=''
  fi
  expect "${name}" "${expected}" "${mode}" "${draft}" "${ref}" "${pr_base}" "${pr_head}"
}

all="mode: full, scenarios: ${scenarios}"
check "merge to main" "mode: fast, scenarios: []" fast "" "" roles/frr/tasks/main.yml
check "nightly" "${all}" full "" ""
check "draft" "mode: skip, scenarios: []" auto true feat/x roles/frr/tasks/main.yml
check "release pull request" "mode: lint, scenarios: []" auto false release-please--branches--main galaxy.yml
check "docs only" "mode: lint, scenarios: []" auto false feat/x README.md docs/x.md roles/frr/README.md
check "hook bump" "mode: lint, scenarios: []" auto false feat/x .pre-commit-config.yaml
check "git hook and shared.mk" "mode: lint, scenarios: []" auto false feat/x .githooks/pre-push shared.mk
check "unknown file" "${all}" auto false feat/x new.mk
check "unknown file under tools" "${all}" auto false feat/x tools/shared.mk
check "one role" 'mode: full, scenarios: ["default","frr"]' auto false feat/x roles/frr/tasks/main.yml
check "role with variants" 'mode: full, scenarios: ["default","kea_dhcp","kea_dhcp_container"]' auto false feat/x roles/kea_dhcp/defaults/main.yml
check "two roles" 'mode: full, scenarios: ["default","frr","kea_dhcp","kea_dhcp_container"]' auto false feat/x roles/frr/a roles/kea_dhcp/a
check "one scenario directory" 'mode: full, scenarios: ["frr"]' auto false feat/x extensions/molecule/frr/verify.yml
check "shared Molecule files" "${all}" auto false feat/x extensions/molecule/shared/x.yml
check "plugin" "${all}" auto false feat/x plugins/filter/x.py
check "role and plugin" "${all}" auto false feat/x roles/frr/a plugins/filter/x.py
check "role without a scenario" 'mode: full, scenarios: ["default"]' auto false feat/x roles/pki/tasks/main.yml
check "auto without pull request SHAs" "${all}" auto false push roles/frr/tasks/main.yml
listed=${scenarios}
scenarios='["default","nope"]'
check "a listed scenario that does not exist" "::error::molecule-scenarios names nope, which has no extensions/molecule/nope/molecule.yml" full "" ""
scenarios='["default","default"]'
check "a list with a duplicate" "::error::molecule-scenarios must be a JSON list of up to 50 distinct scenario names" full "" ""
scenarios='["../x"]'
check "a list with a path" "::error::molecule-scenarios must be a JSON list of up to 50 distinct scenario names" full "" ""
scenarios=${listed}

# Commits the given lines as a file, then checks its change to the lines on stdin.
check_lines() {
  local name=$1 expected=$2 file=$3 before=$4 pinned
  git -C "${repo}" checkout -q -B change "${base}"
  printf '%s\n' "${before}" > "${repo}/${file}"
  commit pins
  pinned=$(git -C "${repo}" rev-parse HEAD)
  cat > "${repo}/${file}"
  commit change
  expect "${name}" "${expected}" auto false feat/x "${pinned}" "$(git -C "${repo}" rev-parse HEAD)"
}

lint="mode: lint, scenarios: []"
old=sha256:$(printf '0%.0s' {1..64})
new=sha256:$(printf '1%.0s' {1..64})
pins="ANSIBLE_LINT := ghcr.io/x/ansible-lint:1.0@${old}
VMALERT_TOOL := quay.io/x/vmalert-tool:v1.0@${old}
MOLECULE_IMAGE := ghcr.io/x/molecule:1.0@${old}"
check_lines "lint pins in tools.mk" "${lint}" tools.mk "${pins}" < <(sed "/LINT\|VMALERT/s/${old}/${new}/" <<< "${pins}")
check_lines "a lint pin removed" "${lint}" tools.mk "${pins}" < <(sed 1d <<< "${pins}")
check_lines "a Molecule pin in tools.mk" "${all}" tools.mk "${pins}" < <(sed "/MOLECULE/s/${old}/${new}/" <<< "${pins}")
check_lines "a lint pin and a Molecule pin" "${all}" tools.mk "${pins}" <<< "${pins//${old}/${new}}"
check_lines "a lint pin that runs a command" "${all}" tools.mk "${pins}" < <(sed "1s/:= .*/:= \$(shell id)/" <<< "${pins}")
check_lines "a recipe in tools.mk" "${all}" tools.mk "${pins}" < <(printf '%s\ntest:\n\ttrue\n' "${pins}")
check_lines "a comment that looks like a diff header" "${all}" tools.mk "-- a/tools.mk" <<< "ANSIBLE_LINT := x"
check_lines "a lint pin in another file" "${all}" extensions/pins.mk "${pins}" < <(sed 1d <<< "${pins}")
check_lines "every pin of lint.mk" "${lint}" lint.mk "$(cat "${root}/lint.mk")" \
  < <(sed -E 's/^([A-Z_]+ := )([a-z0-9./-]+:[^ ]*@sha256:|[0-9.]+$)/\1x\2/' "${root}/lint.mk")

git -C "${repo}" checkout -q -B change "${base}"
mkdir -p "${repo}/roles/frr/files" "${repo}/docs"
seq 50 > "${repo}/roles/frr/files/x"
commit role
role=$(git -C "${repo}" rev-parse HEAD)
git -C "${repo}" mv roles/frr/files/x docs/x
commit move
expect "a role file moved to the docs" 'mode: full, scenarios: ["default","frr"]' auto false feat/x \
  "${role}" "$(git -C "${repo}" rev-parse HEAD)"

# Without a list, every scenario but the Vagrant VMs.
git -C "${repo}" checkout -q -B discover "${base}"
rm -r "${repo}/extensions/molecule/kea_dhcp" "${repo}/extensions/molecule/kea_dhcp_container"
for scenario in default frr vm; do
  mkdir -p "${repo}/extensions/molecule/${scenario}"
  echo --- > "${repo}/extensions/molecule/${scenario}/molecule.yml"
done
printf 'driver:\n  name: vagrant\n' >> "${repo}/extensions/molecule/vm/molecule.yml"
mkdir -p "${repo}/extensions/molecule/shared"
echo --- > "${repo}/extensions/molecule/shared/x.yml"
git -C "${repo}" add -A
git -C "${repo}" -c user.name=t -c user.email=t@example.com commit -q -m scenarios
base=$(git -C "${repo}" rev-parse HEAD)
scenarios=''
all='mode: full, scenarios: ["default","frr"]'
check "discovered scenarios" "${all}" full "" ""
check "discovered, one role" 'mode: full, scenarios: ["default","frr"]' auto false feat/x roles/frr/tasks/main.yml
check "discovered, a VM scenario directory" "${all}" auto false feat/x extensions/molecule/vm/converge.yml

# Scenarios that no role is named after, one of them on Molecule's own default driver.
git -C "${repo}" checkout -q -B unmanaged "${base}"
rm -r "${repo}/extensions/molecule/default" "${repo}/extensions/molecule/frr"
for scenario in lab render; do
  mkdir -p "${repo}/extensions/molecule/${scenario}"
  echo --- > "${repo}/extensions/molecule/${scenario}/molecule.yml"
done
printf 'driver:\n  name: default\n  options:\n    managed: false\nplatforms:\n  - name: vagrant\n' \
  >> "${repo}/extensions/molecule/render/molecule.yml"
git -C "${repo}" add -A
git -C "${repo}" -c user.name=t -c user.email=t@example.com commit -q -m unmanaged
base=$(git -C "${repo}" rev-parse HEAD)
all='mode: full, scenarios: ["lab","render"]'
check "discovered, the default driver" "${all}" full "" ""
check "role that no scenario matches" "${all}" auto false feat/x roles/frr/tasks/main.yml
check "role that no scenario matches, and a scenario directory" "${all}" auto false feat/x \
  extensions/molecule/render/verify.yml roles/frr/tasks/main.yml
check "only the scenario directory" 'mode: full, scenarios: ["render"]' auto false feat/x extensions/molecule/render/verify.yml
none="::error::no Molecule scenario selected, but these can run here: lab render"
scenarios='[]'
check "an empty list in a full run" "${none}" full "" ""
check "an empty list without Molecule" "mode: fast, scenarios: []" fast "" ""
check "an empty list, docs only" "mode: lint, scenarios: []" auto false feat/x README.md
check "an empty list, a role" "${none}" auto false feat/x roles/frr/tasks/main.yml
scenarios=''

git -C "${repo}" checkout -q -B vms "${base}"
rm -r "${repo}/extensions/molecule/lab" "${repo}/extensions/molecule/render"
git -C "${repo}" add -A
git -C "${repo}" -c user.name=t -c user.email=t@example.com commit -q -m vms
base=$(git -C "${repo}" rev-parse HEAD)
check "only VM scenarios" "mode: full, scenarios: []" full "" ""

[ "${failures}" -eq 0 ] || { echo "${failures} case(s) failed"; exit 1; }
