#!/usr/bin/env bash
# Runs the managed-header action's script against scratch collections and checks which files fail it.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT

script=${root}/.github/actions/managed-header/managed-header.sh
literal='# Managed by example.test.web. Do not edit by hand: the next Ansible run overwrites changes.'
template="{{ ('Managed by ' ~ ansible_role_name ~ '. Do not edit by hand: the next Ansible run overwrites changes.') | comment }}"
failures=0

# file <path in the role> <text>
file() {
  mkdir -p "$(dirname "${work}/roles/web/$1")"
  printf '%s\n' "$2" > "${work}/roles/web/$1"
}

# check <name> <the files the script must report, space separated, or "">
check() {
  local name=$1 expected=$2 want=0 got=0 output reported
  if [ -n "${expected}" ]; then want=1; fi
  output=$(cd "${work}" && bash "${script}" 2>&1) || got=$?
  reported=$(sed -n 's|^::error file=roles/web/\(.*\)::.*|\1|p' <<< "${output}" | paste -sd ' ')
  if [ "${got}" = "${want}" ] && [ "${reported}" = "${expected}" ]; then
    echo "ok    ${name}"
  else
    echo "FAIL  ${name}: expected exit ${want} and '${expected}', got exit ${got}: ${output}"
    failures=$((failures + 1))
  fi
  rm -rf "${work}/roles"
}

file tasks/main.yml '---'
check "a role without files or templates passes" ""

file files/probe.sh "#!/bin/sh
${literal}"
file files/alerts.yml "---
${literal}"
file templates/web.conf.j2 "${template}"
check "the literal and the template line pass" ""

file files/sub/probe.sh '#!/bin/sh'
file files/.hidden 'x = 1'
file templates/web.conf.j2 '# {{ ansible_managed }}'
check "a script, a hidden file and ansible_managed fail" "files/.hidden files/sub/probe.sh templates/web.conf.j2"

file files/late.sh "$(printf 'true\n%.0s' {1..15})
${literal}"
check "a header below line 15 fails" "files/late.sh"

file files/dashboards/web.json '{}'
file files/ca.pem 'x'
file templates/data.json.j2 '{}'
check "types without comments are skipped" ""

file templates/web.conf.j2 "${template}
{% include 'part.j2' %}
{% from \"macros.j2\" import x %}"
file tasks/main.yml "text: \"{{ lookup('ansible.builtin.template', 'text.j2') }}\""
file templates/part.j2 'a'
file templates/macros.j2 'b'
file templates/text.j2 'c'
file templates/other.j2 'd'
check "a template inside another file is skipped, an unused one is not" "templates/other.j2"

[ "${failures}" -eq 0 ] || { echo "${failures} case(s) failed"; exit 1; }
