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

check() {
  local name=$1 expected=$2 mode=$3 draft=$4 ref=$5
  shift 5
  git -C "${repo}" checkout -q -B change "${base}"
  for file in "$@"; do
    mkdir -p "${repo}/$(dirname "${file}")"
    echo change >> "${repo}/${file}"
  done
  if [ "$#" -gt 0 ]; then
    git -C "${repo}" add -A
    git -C "${repo}" -c user.name=t -c user.email=t@example.com commit -q -m change
  fi
  local got pr_base=${base} pr_head
  pr_head=$(git -C "${repo}" rev-parse HEAD)
  if [ "${ref}" = push ]; then
    pr_base='' pr_head=''
  fi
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

all="mode: full, scenarios: ${scenarios}"
check "merge to main" "mode: fast, scenarios: []" fast "" "" roles/frr/tasks/main.yml
check "nightly" "${all}" full "" ""
check "draft" "mode: skip, scenarios: []" auto true feat/x roles/frr/tasks/main.yml
check "release pull request" "mode: lint, scenarios: []" auto false release-please--branches--main galaxy.yml
check "docs only" "mode: lint, scenarios: []" auto false feat/x README.md docs/x.md roles/frr/README.md
check "hook bump" "mode: lint, scenarios: []" auto false feat/x .pre-commit-config.yaml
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
