# sessrumnir/shared-workflows

Reusable GitHub Actions workflows and Renovate presets for the sessrumnir
repositories.

## Workflows

- `collection-ci.yml`: lint, build, `ansible-test` and Molecule for
  an Ansible collection. The common checks run through `lint.yml`; the
  collection's own lint, `make-targets` (default `checkov ansible-lint`),
  runs on `PRIVATE_RUNNER` beside the private collections it may need. The
  Molecule scenarios in `large-scenarios` run on `LARGE_RUNNER` where the
  repository sets it, those in `vm-scenarios`, which create their VMs
  through the Kubernetes API, on `VM_RUNNER`, the others on
  `PRIVATE_RUNNER`. The job that selects what a run needs has no use for
  Docker and runs in a job container on `JOBS_RUNNER`, else on
  `PRIVATE_RUNNER`.
- `collection-release.yml`: Release Please, in a job container on
  `JOBS_RUNNER`, else on `PRIVATE_RUNNER`, then build, checksum and attest
  a collection release; the tarball reaches the publish job through the
  Actions cache.
- `collection-train.yml`: merges a waiting Release Please release after a
  green nightly run, in a collection or any other repository, when the
  release pull request's branch contains the tested commit, every
  check of the release pull request passed and it changes only
  `.release-please-manifest.json` and the files `release-please-config.json`
  has Release Please write: each package's changelog, its `extra-files`,
  and the version files of the `simple`, `helm` and `terraform-module`
  release types. The pull request may come from
  `release-please--branches--main` or a component's branch, and may release
  several packages; none of them may change its major version. The App needs
  read access to checks. The job runs in a job container on `JOBS_RUNNER`,
  else on `PRIVATE_RUNNER`.
- `image-build.yml`: lint, build, test, scan and push the images under
  `images/<name>/`; `test.sh` may print `version=<x>` to tag `<x>`. The
  changed images are selected on `JOBS_RUNNER`, else `PRIVATE_RUNNER`. The
  build runs on a runner that holds a BuildKit credential and runs no
  repository code: `BUILD_RUNNER` for `main`'s push, schedule and dispatch
  runs, `PR_BUILD_RUNNER` (a separate BuildKit) for everything else; a
  pull request build fails when `PR_BUILD_RUNNER` is unset. The test, scan and
  SBOM run on `PRIVATE_RUNNER`, the scan and SBOM with the owner's pinned
  `trivy` image. The jobs hand the image on through the Actions cache, not
  artifacts, so builds do not use the plan's storage.

  With the repository variable `CI_REGISTRY` set to `true`, `main` hands the
  image on through `<registry>/<owner>-ci/<repo>/<image>` instead and keeps
  its BuildKit layer cache there as `buildcache`. The push job copies the
  tested digest to GHCR unchanged. Pull requests only read that cache. The
  runners mount the registry's robot as
  `/etc/ci-registry/{registry,username,password}`: a robot that may push on
  `main`'s builder only, a pull-only one elsewhere. The registry host comes
  only from the runner, and the jobs mask it in their logs. The runners also
  mount the registry's CA in `/etc/ci-registry-ca`. Each pushed image is
  signed keyless and carries its SBOM as an attestation:

  ```sh
  cosign verify --certificate-oidc-issuer https://token.actions.githubusercontent.com \
    --certificate-identity-regexp '^https://github\.com/sessrumnir/shared-workflows/\.github/workflows/image-build\.yml@' \
    --certificate-github-workflow-repository <owner>/<repo> \
    --certificate-github-workflow-ref refs/heads/main <image>@<digest>
  ```

  The certificate names this reusable workflow; the calling repository and
  branch are checked separately. `verify-attestation --type spdxjson` with
  the same flags checks the SBOM.

- `image-scan.yml`: scans the published `ghcr.io/<owner>/<image>:stable`
  (input `tag`) of every image under `images/<name>/` with trivy, with no
  build: a fixable finding is fixed by a version bump in a pull request.
  Every scan downloads the trivy DB; a private repository may pull it from
  `TRIVY_DB_REPOSITORY`. Only a run that is not scheduled uses a
  [Trivy server](#trivy-server). One open issue tracks the result: a failed
  scan opens it or comments the failed images on it, a clean one closes it.
  The caller grants `packages: read`, `issues: write` and `actions: read`.
- `lint.yml`: the common checks, each a container action under
  `.github/actions/` with a pinned tool image and no network or Docker
  daemon needed; checkov skips its update check and every trivy call in
  this repository its version check and telemetry, so a step without DNS
  does not wait for a resolver and no scan reports home. Each action names
  its `entrypoint:` and passes literal arguments with no shell syntax, as ARC's `kubernetes-novolume` mode needs;
  a step writes no outputs and nothing to the workspace. The checks: file
  hygiene, actionlint, workflow-rules (a job with `container:` must set a
  shell for its `run:` steps, which otherwise run in `sh`), gitleaks, the
  Renovate config validator and markdownlint, then optionally hadolint on the root `Containerfile`, checkov, trivy and lychee's link check (`lychee: true`,
  configured by the repository's `.lychee.toml`, offline there).
  `lychee-online-config` names a second config with `offline = false`; a
  `links` job on a runner with network then checks the external links too,
  with the run's own read-only token. zizmor runs in its own
  job with its image as the job container, so it can reach GitHub, and gets
  the job's own read-only token for its online audits. `trivy-lockfiles` (on
  by default) scans the lockfiles for fixable HIGH and CRITICAL
  vulnerabilities in a job with the trivy image as its container. It lists
  every finding, but a pull request fails only on the findings its base does
  not have (same file, package and vulnerability), so a finding already on
  the base, tracked by Dependabot alerts or `image-scan.yml`, does not block
  every pull request; a push fails on any finding. It
  downloads the DB from Trivy's default source, or for a private repository
  from the registry in the repository variable `TRIVY_DB_REPOSITORY`, on
  every run, unless `TRIVY_SERVER` names a [Trivy server](#trivy-server).
  A private repository runs these jobs on `JOBS_RUNNER`,
  a runner that starts each step as its own container
  without Docker (ARC's Kubernetes container mode), or on `PRIVATE_RUNNER`
  where that is unset; public ones on GitHub-hosted runners. `make-targets`
  adds the repository's own make targets, on `PRIVATE_RUNNER`.
- `pr-title.yml`: requires a Conventional Commit pull request title. Runs
  where `lint.yml`'s checks run.

A finding that is present but not exploitable is recorded as an OpenVEX
statement in the calling repository's `.vex/<name>.json`, reviewed in a pull
request like any change, instead of an ignore file. The lockfiles check, the
image test and the image scan pass every such file to trivy as `--vex`, which
lists the finding as suppressed instead of failing on it. Name the package with
its version in `products`, such as `pkg:pypi/mcp@1.29.0`: a later version is
not covered and is scanned again.

```json
{
  "@context": "https://openvex.dev/ns/v0.2.0",
  "@id": "https://github.com/<owner>/<repo>/blob/main/.vex/<name>.json",
  "author": "<owner>",
  "timestamp": "2026-12-11T00:00:00Z",
  "version": 1,
  "statements": [
    {
      "vulnerability": { "name": "CVE-…" },
      "products": [{ "@id": "pkg:pypi/<package>@<version>" }],
      "status": "not_affected",
      "justification": "vulnerable_code_not_in_execute_path",
      "impact_statement": "Why the vulnerable code never runs here."
    }
  ]
}
```

The workflows keep their decisions out of the YAML: each is a bash script
beside a composite action under `.github/actions/`, and `tests/` runs the
scripts directly.

- `select-images`: the images a push or pull request rebuilds.
- `lockfiles`: `lint.yml`'s lockfile scan and, on a pull request, the findings
  its base does not have. POSIX sh, as the trivy image has no bash.
- `image-scan`: `image-scan.yml`'s scan of one published image, POSIX sh too.
- `trivy-server`: no action, only the script with which `lockfiles`,
  `image-scan` and `image-test` ask whether the trivy server answers.
- `select-checks`: what a `collection-ci.yml` run needs (skip, lint, fast or
  full) and which Molecule scenarios. A pull request that only moves lint
  pins in `tools.mk` or `lint.mk` gets lint; a pin the script does not know,
  or any other line there, starts every scenario.
- `managed-header`: fails `collection-ci.yml` when a file under a role's
  `files/` or `templates/` lacks the line `Managed by <role>. Do not edit by
  hand: the next Ansible run overwrites changes.` in its first 15 lines. JSON,
  keys, certificates and templates that another file includes are skipped;
  `copy` with `content:` is not covered. `managed-header: false` turns it off
  for a collection that renders device configuration.
- `merge-release`: `collection-train.yml`'s checks before it merges a
  release.
- `ci-registry`: logs in to the mounted robot's registry and masks its host.
- `collections-cache`: restores the collections from `requirements.yml` out
  of the runner's `~/.cache`, keyed on the file's hash, so `make deps` asks
  no Galaxy server; a miss installs them and stores them there.
- `image-build`, `image-load`, `image-test`, `image-push`: the steps of
  `image-build.yml`'s build, test and push jobs, for both hand-offs.

Pin a release by commit SHA:

```yaml
jobs:
  ci:
    uses: sessrumnir/shared-workflows/.github/workflows/collection-ci.yml@<sha> # vX.Y.Z
```

Inputs and secrets are declared at the top of each workflow.

### lint.mk

`lint.mk` holds `lint.yml`'s checks as make targets with the same pinned
images, and the commit hook. A container action needs its image as a literal,
so the pins stand in both places; `tests/lint-pins-test.sh` fails when they
differ. A repository reads the file at the commit its `ci.yml` pins, so a bump
of that commit moves CI, `make lint` and the hooks together. The makefile has:

```make
include shared.mk
```

`shared.mk` is a copy of `templates/shared.mk`:

- It downloads the file once per commit into `~/.cache`; a failed download
  stops make. `GITHUB_RAW_MIRROR` is the base URL,
  with a final slash, of a raw proxy of `https://raw.githubusercontent.com/`.
- `CHECKOV_ARGS`, `RENOVATE_ARGS` and `TRIVY_SKIP_DIRS` are set before the
  include. A repository adds its own targets as prerequisites of `lint`, and
  the fast ones of `staged`:

  ```make
  lint: ansible-lint molecule-names
  staged: $(if $(filter extensions/molecule/%,$(STAGED_FILES)),molecule-names)
  ```

- `make hooks` turns on `.githooks`. This repository's `pre-commit`,
  `pre-push` and `.pre-commit-config.yaml` are the ones to copy: a commit runs
  `make staged` on the staged content, a push all of `make lint`. The commit
  hook needs `uv`.
- zizmor's online audits and the lockfile scan run in `lint.yml` only.

### Trivy server

Without a server every vulnerability scan downloads trivy's database and
unpacks 2 GB of it. A private repository whose runners reach a
`trivy server` names it in the repository variable `TRIVY_SERVER`, such as
`http://trivy.example.com:4954`; the lockfiles check, the image test and the
image scan then send it what they found and get the findings back. VEX files,
severities and the comparison with the base stay with the job.

- Before the scan the job asks the server's `/healthz`. Without an answer
  within 5 seconds it prints a warning and scans standalone, as without the
  variable.
- A server that goes away during the scan fails the job; a rerun scans again.
- Every job that uses the server can also write to its scan cache. The
  scheduled run of `image-scan.yml` therefore always scans standalone.
- The secret and misconfiguration scan and the SBOM never use it, and a scan
  that finds a JAR still downloads the Java database.
- Run the server with the version of the pinned `trivy` image.

## Renovate presets

- `local>sessrumnir/shared-workflows//renovate/default`
- `local>sessrumnir/shared-workflows//renovate/collection`

In a collection, updates of own collections and images open before 06:00 UTC
and only while fewer than three Renovate pull requests are open, because each
runs every Molecule scenario. The lint images of `tools.mk` and the images
that only Molecule uses have a pull request of their own. A tick on the
dependency dashboard starts an urgent update sooner.

The collection preset releases a `galaxy.yml` change as a `fix`. Write each
dependency range as the tested major in bare majors, `>=14,<15`: minor
releases leave it alone, and a major update writes `>=15,<16`, while
`>=14.0.0,<15.0.0` would become `>=15.0.0,<15.1.0`.
The new major is read from the release tags in
`ansible-collections/<namespace>.<name>` on GitHub; a collection whose
repository has another name needs a rule in the preset.

A collection installed from git in `requirements.yml` or `collections.yml`
is pinned by commit, with the release tag as a comment. The default preset
updates both together:

```yaml
- source: git+https://github.com/ansible-collections/community.docker.git
  type: git
  version: ade613b433b4511d918141ad926b88b5c623a207 # 5.4.2
```

The collection preset also updates a Vagrant box in
`extensions/molecule/*/molecule.yml`, where `box_version` follows `box`. It
reads the versions from the Vagrant catalogue, takes only those with a
libvirt box, and reads the release date from the version. CI never boots the
box, so such an update does not merge by itself: a person merges it after a
Vagrant run.

`make lint` validates both with `renovate-config-validator --strict
--no-global`, as repository config, so a broken preset fails here before a
release instead of stopping Renovate in every repository.

## Development

```sh
make lint test   # every tool in its own pinned image; needs Docker
make hooks       # run make staged before every commit and make lint before every push
```
