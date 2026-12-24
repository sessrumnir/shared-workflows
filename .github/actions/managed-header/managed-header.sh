#!/usr/bin/env bash
# Fails when a file under roles/*/files or roles/*/templates lacks the managed header in its first
# 15 lines. Skips the types without comments (JSON, keys and certificates) and a template that
# another file includes, imports or reads with a template lookup: its text lands in that file.
set -euo pipefail
shopt -s nullglob globstar dotglob

header='Managed by .*\. Do not edit by hand: the next Ansible run overwrites changes\.'
part="(\b(include|import|from)|\blookup\(\s*['\"](ansible\.builtin\.)?template['\"],)\s*['\"]\K[^'\"]+"

declare -A parts=()
while IFS= read -r name; do
  parts[${name##*/}]=1
done < <(grep -rhoP --include='*.j2' --include='*.yml' "${part}" roles || true)

checked=0 missing=0
for file in roles/*/files/** roles/*/templates/**; do
  if [ ! -f "${file}" ]; then
    continue
  fi
  case ${file} in
    *.json | *.json.j2 | *.json.in.j2 | *.pem | *.crt | *.key | *.asc) continue ;;
    roles/*/templates/*) if [ -n "${parts[${file##*/}]:-}" ]; then continue; fi ;;
  esac
  checked=$((checked + 1))
  if ! head -n 15 "${file}" | grep -qE "${header}"; then
    echo "::error file=${file}::no managed header in the first 15 lines"
    missing=$((missing + 1))
  fi
done
echo "managed header: ${checked} files checked, ${missing} without it"
[ "${missing}" = 0 ]
