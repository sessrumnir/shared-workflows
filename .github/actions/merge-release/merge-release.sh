#!/usr/bin/env bash
# Merges the open Release Please pull request of REPO when main is still TESTED, the pull request's
# branch contains TESTED, every check of its head passed, and it changes only release metadata
# within one major version per package and lists no breaking change. Release metadata is the
# manifest plus the files release-please-config.json tells Release Please to write: each package's
# changelog, version file of its release type and extra files.
set -euo pipefail

api() {
  curl -fsSL -H "Authorization: Bearer ${GH_TOKEN}" \
    -H "X-GitHub-Api-Version: 2022-11-28" "${GITHUB_API_URL:-https://api.github.com}/repos/${REPO}/$1" "${@:2}"
}
raw() {
  api "contents/$1" -H "Accept: application/vnd.github.raw+json"
}
manifest() {
  raw ".release-please-manifest.json?ref=$1"
}

prs=$(api "pulls?state=open&base=main&per_page=100" \
  | jq '[.[] | select(.head.ref | test("^release-please--branches--main(--components--.+)?$"))]')
case "$(jq length <<< "${prs}")" in
  0) echo "No release is waiting."; exit 0 ;;
  1) pr=$(jq '.[0]' <<< "${prs}") ;;
  *) echo "::error::several open release pull requests; merge one by hand."; exit 1 ;;
esac
if [ "$(jq -r '.head.repo.full_name' <<< "${pr}")" != "${REPO}" ]; then
  echo "::error::the release pull request does not come from ${REPO}"
  exit 1
fi
number=$(jq -r .number <<< "${pr}")
head=$(jq -r .head.sha <<< "${pr}")

if [ "$(api commits/main | jq -r .sha)" != "${TESTED}" ]; then
  echo "::notice::main moved after ${TESTED} was tested; the next run releases #${number}."
  exit 0
fi
compare=$(api "compare/${TESTED}...${head}")
if ! jq -e '.behind_by == 0' <<< "${compare}" > /dev/null; then
  echo "::notice::#${number} does not contain ${TESTED}, which was tested; the next run releases it."
  exit 0
fi
checks=$(api "commits/${head}/check-runs?per_page=100")
total=$(jq .total_count <<< "${checks}")
if [ "${total}" -eq 0 ]; then
  echo "::error::#${number} has no checks on ${head}; merge it by hand once they are green."
  exit 1
fi
if [ "${total}" -gt "$(jq '.check_runs | length' <<< "${checks}")" ]; then
  echo "::error::#${number} has more than 100 checks; merge it by hand once they are green."
  exit 1
fi
red=$(jq -r '.check_runs[] | select(.status == "completed" and (.conclusion | IN("success", "neutral", "skipped") | not)) | .name' <<< "${checks}")
if [ -n "${red}" ]; then
  echo "::error::#${number} has failed checks: ${red//$'\n'/, }"
  exit 1
fi
if jq -e 'any(.check_runs[]; .status != "completed")' <<< "${checks}" > /dev/null; then
  echo "::notice::the checks of #${number} are still running; the next run releases it."
  exit 0
fi
files=$(jq -er 'if (.files | length) > 0 and (.files | length) < 300 then .files[].filename else error("no complete file list") end' <<< "${compare}")
release_files=$(raw "release-please-config.json?ref=${TESTED}" | jq -r '
  def re: gsub("(?<c>[.^$*+?()\\[\\]{}|\\\\])"; "\\\(.c)");
  "\\.release-please-manifest\\.json",
  (. as $c | .packages | to_entries[] | .value as $p
    | (if .key == "." then "" else (.key | sub("/+$"; "") | re) + "/" end) as $dir
    | def opt($k; $d): $p[$k] // $c[$k] // $d;
    $dir + (opt("changelog-path"; "CHANGELOG.md") | re),
    (opt("extra-files"; [])[] | if type == "string" then . else .path end
      | if startswith("/") then ltrimstr("/") | re else $dir + re end),
    (opt("release-type"; "node") as $type
      | if $type == "simple" then $dir + (opt("version-file"; "version.txt") | re)
        elif $type == "helm" then $dir + "Chart\\.yaml"
        elif $type == "terraform-module" then $dir + "(.+/)?(README\\.md|readme\\.md|versions\\.tf|versions\\.tf\\.json|metadata\\.yaml)"
        else empty end))')
other=$(grep -v -x -E -f <(echo "${release_files}") <<< "${files}" || true)
if [ -n "${other}" ]; then
  echo "::error::#${number} changes more than release metadata: ${other//$'\n'/ }"
  exit 1
fi

# Each package whose version changes, as "<package> <old> <new>"; a new package starts from 0.0.0.
old=$(manifest "${TESTED}")
new=$(manifest "${head}")
releases=$(jq -r --argjson old "${old}" \
  'to_entries[] | select(.value != $old[.key]) | "\(.key) \($old[.key] // "0.0.0") \(.value)"' <<< "${new}")
if [ -z "${releases}" ]; then
  echo "::error::#${number} changes no version; merge it by hand."
  exit 1
fi
summary="" versions=""
while read -r package old new; do
  name=${package}
  if [ "${name}" = . ]; then name=""; fi
  for v in "${old}" "${new}"; do
    if ! [[ ${v} =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
      echo "::error::release version ${name:+${name} }${v} is not MAJOR.MINOR.PATCH; merge #${number} by hand."
      exit 1
    fi
  done
  if [ "${old%%.*}" != "${new%%.*}" ]; then
    echo "::notice::${name:+${name} }${old} -> ${new} is a major release; merge #${number} by hand."
    exit 0
  fi
  summary+="${summary:+, }${name:+${name} }${old} -> ${new}"
  versions+="${versions:+, }${name:+${name} }${new}"
done <<< "${releases}"
if jq -r '.body // ""' <<< "${pr}" | grep -q -i 'BREAKING CHANGE'; then
  echo "::notice::${versions} lists breaking changes; merge #${number} by hand."
  exit 0
fi
api "pulls/${number}/merge" -X PUT -d "{\"merge_method\":\"squash\",\"sha\":\"${head}\"}" > /dev/null
echo "Merged #${number}: ${summary}"
