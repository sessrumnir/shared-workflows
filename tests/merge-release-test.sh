#!/usr/bin/env bash
# Runs the merge-release action's script against a fake GitHub API, a curl on PATH that answers
# from fixture files and records merges, and checks what it decides for each release state.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT

script=${root}/.github/actions/merge-release/merge-release.sh
api=${work}/api
mkdir -p "${work}/bin"
cat > "${work}/bin/curl" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
url='' method=GET data=''
while [ "$#" -gt 0 ]; do
  case $1 in
    -X) method=$2; shift ;;
    -d) data=$2; shift ;;
    -H) shift ;;
    http*) url=$1 ;;
  esac
  shift
done
path=${url#"${GITHUB_API_URL}/repos/${REPO}/"}
if [ "${method}" = PUT ]; then
  echo "${path} ${data}" >> "${FAKE_API}/merged"
  echo '{}'
  exit 0
fi
file=${FAKE_API}/$(tr '/?&=:.' '______' <<< "${path}")
if [ ! -f "${file}" ]; then
  echo "curl: (22) The requested URL returned error: 404 ${path}" >&2
  exit 22
fi
cat "${file}"
EOF
chmod +x "${work}/bin/curl"

repo=sessrumnir/ansible-x
tested=1111111111111111111111111111111111111111
base=2222222222222222222222222222222222222222
head=3333333333333333333333333333333333333333
pulls="pulls?state=open&base=main&per_page=100"
failures=0

serve() {
  cat > "${api}/$(tr '/?&=:.' '______' <<< "$1")"
}

pr() {
  jq -n --arg repo "${1:-${repo}}" --arg ref "${2:-release-please--branches--main}" --arg body "${3:-}" \
    --arg base "${base}" --arg head "${head}" \
    '{number: 7, body: $body, base: {sha: $base}, head: {sha: $head, ref: $ref, repo: {full_name: $repo}}}'
}

# What the release branch changes after the tested commit, which it contains.
files() {
  jq -cn '{behind_by: 0, files: [$ARGS.positional[] | {filename: .}]}' --args "$@"
}

# Check runs as name:status:conclusion triples.
checks() {
  jq -cn '[$ARGS.positional[] | split(":") | {name: .[0], status: .[1], conclusion: (.[2] | select(. != "") // null)}]
    | {total_count: length, check_runs: .}' --args "$@" | serve "commits/${head}/check-runs?per_page=100"
}

# A release from 0.4.1 to 0.5.0 that main, still at the tested commit, is waiting for.
release() {
  rm -rf "${api}"
  mkdir -p "${api}"
  pr | jq -s . | serve "${pulls}"
  echo "{\"sha\": \"${tested}\"}" | serve commits/main
  checks lint:completed:success molecule:completed:skipped title:completed:neutral
  files CHANGELOG.md .release-please-manifest.json galaxy.yml | serve "compare/${tested}...${head}"
  echo '{".": "0.4.1"}' | serve "contents/.release-please-manifest.json?ref=${tested}"
  echo '{".": "0.5.0"}' | serve "contents/.release-please-manifest.json?ref=${head}"
  config '{"release-type": "simple", "packages": {".": {"extra-files": ["galaxy.yml"]}}}'
}

config() {
  serve "contents/release-please-config.json?ref=${tested}" <<< "$1"
}

check() {
  local name=$1 expected=$2 merged=$3 got status=0 did=no
  got=$(PATH="${work}/bin:${PATH}" FAKE_API=${api} GITHUB_API_URL=https://api.test GH_TOKEN=t \
    REPO=${repo} TESTED=${tested} bash "${script}" 2>&1 | tail -n 1) || status=$?
  if [ -f "${api}/merged" ]; then
    did=$(cat "${api}/merged")
  fi
  if [ "${got}" = "${expected}" ] && [ "${did}" = "${merged}" ]; then
    echo "ok    ${name}"
  else
    echo "FAIL  ${name}: expected '${expected}' and merge '${merged}', got '${got}' (exit ${status}) and merge '${did}'"
    failures=$((failures + 1))
  fi
}

merge="pulls/7/merge {\"merge_method\":\"squash\",\"sha\":\"${head}\"}"

release
check "a tested release" "Merged #7: 0.4.1 -> 0.5.0" "${merge}"

release
echo '[]' | serve "${pulls}"
check "no release" "No release is waiting." no

release
{ pr; pr; } | jq -s . | serve "${pulls}"
check "two releases" "::error::several open release pull requests; merge one by hand." no

release
pr someone/ansible-x | jq -s . | serve "${pulls}"
check "from a fork" "::error::the release pull request does not come from ${repo}" no

release
pr "${repo}" other | jq -s . | serve "${pulls}"
check "another branch" "No release is waiting." no

release
{ pr "${repo}" other; pr "${repo}" release-please--branches--main--components--x; } | jq -s . | serve "${pulls}"
check "a component's branch" "Merged #7: 0.4.1 -> 0.5.0" "${merge}"

release
echo '{"sha": "4444444444444444444444444444444444444444"}' | serve commits/main
check "main moved" "::notice::main moved after ${tested} was tested; the next run releases #7." no

release
files CHANGELOG.md .release-please-manifest.json galaxy.yml | jq -c '.behind_by = 1' | serve "compare/${tested}...${head}"
check "a release branch behind the tested commit" \
  "::notice::#7 does not contain ${tested}, which was tested; the next run releases it." no

release
checks
check "no checks" "::error::#7 has no checks on ${head}; merge it by hand once they are green." no

release
jq -cn '{total_count: 101, check_runs: [range(100) | {name: "x", status: "completed", conclusion: "success"}]}' \
  | serve "commits/${head}/check-runs?per_page=100"
check "more checks than one page" "::error::#7 has more than 100 checks; merge it by hand once they are green." no

release
checks lint:completed:failure molecule:in_progress: title:completed:success build:completed:timed_out
check "failed checks" "::error::#7 has failed checks: lint, build" no

release
checks lint:completed:success molecule:queued:
check "checks still running" "::notice::the checks of #7 are still running; the next run releases it." no

release
files CHANGELOG.md roles/x/tasks/main.yml plugins/x.py | serve "compare/${tested}...${head}"
check "more than metadata" "::error::#7 changes more than release metadata: roles/x/tasks/main.yml plugins/x.py" no

release
files CHANGELOG.md README.md .release-please-manifest.json | serve "compare/${tested}...${head}"
check "a file the config does not name" "::error::#7 changes more than release metadata: README.md" no

release
files CHANGELOG.md .release-please-manifest.json x/version.txt | serve "compare/${tested}...${head}"
config '{"release-type": "simple", "packages": {".": {"version-file": "x/version.txt"}}}'
check "a version file in a subdirectory" "Merged #7: 0.4.1 -> 0.5.0" "${merge}"

release
files CHANGELOG.md .release-please-manifest.json version.txt | serve "compare/${tested}...${head}"
config '{"release-type": "simple", "packages": {".": {"version-file": "x/version.txt"}}}'
check "a version file the config does not name" "::error::#7 changes more than release metadata: version.txt" no

release
files CHANGELOG.md .release-please-manifest.json Chart.yaml README.md | serve "compare/${tested}...${head}"
config '{"release-type": "helm", "packages": {".": {"extra-files": [{"type": "generic", "path": "README.md"}]}}}'
check "a Helm chart" "Merged #7: 0.4.1 -> 0.5.0" "${merge}"

release
files .release-please-manifest.json m/a/CHANGELOG.md m/a/README.md m/a/sub/versions.tf docs/a.md \
  | serve "compare/${tested}...${head}"
config '{"release-type": "terraform-module", "packages": {"m/a": {"extra-files": [{"type": "generic", "path": "/docs/a.md"}]}}}'
echo '{"m/a": "0.4.1"}' | serve "contents/.release-please-manifest.json?ref=${tested}"
echo '{"m/a": "0.5.0"}' | serve "contents/.release-please-manifest.json?ref=${head}"
check "a Terraform module" "Merged #7: m/a 0.4.1 -> 0.5.0" "${merge}"

release
files | serve "compare/${tested}...${head}"
check "no file list" "jq: error (at <stdin>:1): no complete file list" no

release
echo '{".": "1.0.0"}' | serve "contents/.release-please-manifest.json?ref=${head}"
check "a major release" "::notice::0.4.1 -> 1.0.0 is a major release; merge #7 by hand." no

release
echo '{".": "0.5.0-rc.1"}' | serve "contents/.release-please-manifest.json?ref=${head}"
check "not MAJOR.MINOR.PATCH" "::error::release version 0.5.0-rc.1 is not MAJOR.MINOR.PATCH; merge #7 by hand." no

release
pr "${repo}" release-please--branches--main $'### Features\n\n* **x:** BREAKING CHANGE: y' | jq -s . | serve "${pulls}"
check "a breaking change" "::notice::0.5.0 lists breaking changes; merge #7 by hand." no

release
echo '{".": "0.5.0"}' | serve "contents/.release-please-manifest.json?ref=${head}"
echo '{".": "0.5.0"}' | serve "contents/.release-please-manifest.json?ref=${tested}"
check "no version change" "::error::#7 changes no version; merge it by hand." no

release
files a/CHANGELOG.md a/version.txt b/CHANGELOG.md b/version.txt .release-please-manifest.json \
  | serve "compare/${tested}...${head}"
config '{"release-type": "simple", "packages": {"a": {}, "b": {}, "c": {}, "d": {}}}'
echo '{"a": "0.4.1", "b": "1.2.3", "c": "0.1.0"}' | serve "contents/.release-please-manifest.json?ref=${tested}"
echo '{"a": "0.5.0", "b": "1.2.4", "c": "0.1.0", "d": "0.1.0"}' \
  | serve "contents/.release-please-manifest.json?ref=${head}"
check "several packages" "Merged #7: a 0.4.1 -> 0.5.0, b 1.2.3 -> 1.2.4, d 0.0.0 -> 0.1.0" "${merge}"

release
echo '{"a": "0.4.1", "b": "1.2.3"}' | serve "contents/.release-please-manifest.json?ref=${tested}"
echo '{"a": "0.5.0", "b": "2.0.0"}' | serve "contents/.release-please-manifest.json?ref=${head}"
check "a major release of one package" "::notice::b 1.2.3 -> 2.0.0 is a major release; merge #7 by hand." no

release
pr "${repo}" release-please--branches--main 'BREAKING CHANGE: y' | jq -s . | serve "${pulls}"
echo '{"a": "0.4.1", "b": "1.2.3"}' | serve "contents/.release-please-manifest.json?ref=${tested}"
echo '{"a": "0.5.0", "b": "1.3.0"}' | serve "contents/.release-please-manifest.json?ref=${head}"
check "breaking changes in several packages" "::notice::a 0.5.0, b 1.3.0 lists breaking changes; merge #7 by hand." no

[ "${failures}" -eq 0 ] || { echo "${failures} case(s) failed"; exit 1; }
