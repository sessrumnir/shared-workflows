#!/usr/bin/env bash
# Writes mode=<skip|lint|fast|full> and scenarios=<JSON list> to GITHUB_OUTPUT for collection-ci.
set -euo pipefail

# Every scenario but the Vagrant VMs, which need a hypervisor.
runnable=$(for file in extensions/molecule/*/molecule.yml; do
             if [ -f "${file}" ] && ! [[ $(sed -n '/^driver:/,/^[^ #]/p' "${file}") =~ name:\ *[\"\']?vagrant ]]; then
               basename "$(dirname "${file}")"
             fi
           done | jq -Rcs 'split("\n") | map(select(length > 0))')

if [ -n "${SCENARIOS}" ]; then
  all=$(jq -c . <<< "${SCENARIOS}")
  if ! jq -e 'type == "array" and length <= 50 and all(.[]; type == "string" and test("^[a-z0-9_-]+$")) and length == (unique | length)' <<< "${all}" > /dev/null; then
    echo "::error::molecule-scenarios must be a JSON list of up to 50 distinct scenario names"
    exit 1
  fi
  for scenario in $(jq -r '.[]' <<< "${all}"); do
    if [ ! -f "extensions/molecule/${scenario}/molecule.yml" ]; then
      echo "::error::molecule-scenarios names ${scenario}, which has no extensions/molecule/${scenario}/molecule.yml"
      exit 1
    fi
  done
else
  all=${runnable}
fi

# Writes the decision as job outputs: a mode and a JSON list of scenarios.
emit() {
  if [ "$1" = full ] && [ "$2" = '[]' ] && [ "${runnable}" != '[]' ]; then
    echo "::error::no Molecule scenario selected, but these can run here: $(jq -r 'join(" ")' <<< "${runnable}")"
    exit 1
  fi
  echo "mode=$1" >> "${GITHUB_OUTPUT}"
  echo "scenarios=$2" >> "${GITHUB_OUTPUT}"
  echo "mode: $1, scenarios: $2"
}

# Files that need lint and nothing else.
lint_only() {
  [[ $1 =~ (\.md$|^docs/|^license$|^LICENSE$|^\.markdownlint|^\.pre-commit-config\.yaml$|^\.githooks/|^shared\.mk$|^(\.github/)?renovate\.json$|^\.gitignore$|^\.gitleaks\.toml$) ]]
}

# The pins in tools.mk and lint.mk that only lint targets read, one NAME := value a line.
lint_pin='^[+-](ACTIONLINT|ANSIBLE_LINT|CHECKOV|GITLEAKS|HADOLINT|MARKDOWNLINT|PRE_COMMIT_HOOKS|PRE_COMMIT_VERSION|RENOVATE_CONFIG_VALIDATOR|TRIVY|VMALERT_TOOL|WORKFLOW_RULES|ZIZMOR) := [A-Za-z0-9./:@_-]+$'

# A pin file whose every changed line is a lint pin. Any other line may matter to Molecule.
lint_pins_only() {
  [[ $1 =~ ^(tools|lint)\.mk$ ]] || return 1
  local lines
  lines=$(git diff --unified=0 "${BASE}...${HEAD}" -- "$1" | sed '1,/^@@/d' | grep '^[+-]') || return 1
  ! grep -qvE "${lint_pin}" <<< "${lines}"
}

# The scenarios a role change needs: default, the role's own and its variants (kea_dhcp_*).
scenarios_for_role() {
  jq -c --arg role "$1" '[.[] | select(. == "default" or . == $role or startswith($role + "_"))]' <<< "${all}"
}

# A pull request: lint alone for lint-only files and lint pins; otherwise the scenarios of the touched
# roles or scenario directories, and every scenario for anything else, a role that no scenario
# matches included.
select_from_diff() {
  local needs=lint selected='[]' file add
  while IFS= read -r file; do
    if [ -z "${file}" ] || lint_only "${file}" || lint_pins_only "${file}"; then
      continue
    fi
    needs=full
    if [[ ${file} =~ ^roles/([^/]+)/ ]]; then
      add=$(scenarios_for_role "${BASH_REMATCH[1]}")
      if [ "${add}" = '[]' ]; then
        selected=${all}
        break
      fi
      selected=$(jq -c --argjson add "${add}" '. + $add' <<< "${selected}")
    elif [[ ${file} =~ ^extensions/molecule/([^/]+)/ ]] && jq -e --arg s "${BASH_REMATCH[1]}" 'index($s)' <<< "${all}" > /dev/null; then
      selected=$(jq -c --arg s "${BASH_REMATCH[1]}" '. + [$s]' <<< "${selected}")
    else
      selected=${all}
      break
    fi
  done < <(git diff --name-only --no-renames "${BASE}...${HEAD}")
  if [ "${needs}" = lint ]; then
    emit lint '[]'
  else
    emit full "$(jq -c --argjson all "${all}" '$all - ($all - .)' <<< "${selected}")"
  fi
}

case "${MODE}" in
  fast) emit fast '[]' ;;
  full) emit full "${all}" ;;
  auto)
    if [ "${DRAFT}" = true ]; then
      emit skip '[]'
    elif [ -z "${BASE}" ] || [ -z "${HEAD}" ]; then
      emit full "${all}"
    elif [[ ${HEAD_REF} == release-please--* ]]; then
      emit lint '[]'
    else
      select_from_diff
    fi
    ;;
  *) echo "::error::unknown mode ${MODE}"; exit 1 ;;
esac
