# The checks of lint.yml as make targets, for the git hooks and make lint of every repository. A
# makefile downloads this file at the commit its workflows pin and includes it; see the readme.

# Tool images, each pinned by version and digest as in .github/actions; Renovate updates both.
ACTIONLINT := ghcr.io/sessrumnir/actionlint:1.7.12@sha256:0d02fd0874db05aa5514836bcffdca439b91d532af877bfabcfdbedab9fb5c53
CHECKOV := ghcr.io/sessrumnir/checkov:3.4.14@sha256:be438089927915f15afa75b6f61d3d3d28e5ef9a356cd04ae4f93204275f6195
GITLEAKS := ghcr.io/sessrumnir/gitleaks:8.30.1@sha256:417a35faa43125e22eac1c93b9db4250731c05f09db0299787d4f1ee4341c0d6
HADOLINT := ghcr.io/sessrumnir/hadolint:2.15.1@sha256:c7ae45cee776eb61a25acbaefe8273e550be9a836172df00e408ff273b4c6c63
MARKDOWNLINT := ghcr.io/sessrumnir/markdownlint:0.50.1@sha256:2c9054b5f70c5a8775f8e16b3028f1a18b756fba0552c03c41005d0bec307c18
PRE_COMMIT_HOOKS := ghcr.io/sessrumnir/pre-commit-hooks:6.0.0@sha256:71db0426c0f617a567084797ddbe516fd53eac77746bbfc0c08aa9625095954d
RENOVATE_CONFIG_VALIDATOR := ghcr.io/sessrumnir/renovate-config-validator:44.176.1@sha256:9a04d218ee2681d38b79b4d7c201fcf7978053cb05f130ea985980f720471e77
TRIVY := ghcr.io/sessrumnir/trivy:0.77.0@sha256:1fec1176c6c1ad15e216acd1e4f905086bd4bb9834e625f9f29bd3630d16a67d
WORKFLOW_RULES := ghcr.io/sessrumnir/workflow-rules:0.1.0@sha256:2fa23c18d49c5e7197403d61fbaa7b88166f87a204003f4aee34fd4a3f1bd1ee
ZIZMOR := ghcr.io/sessrumnir/zizmor:1.31.1@sha256:6aba70f2a81b945bae420ba2a54d79f63c310a3b7ee01b39952c68ce8fd4aa39
# renovate: datasource=pypi depName=pre-commit
PRE_COMMIT_VERSION := 4.7.0

# A repository sets these before the include where its checks differ from lint.yml's defaults.
CHECKOV_ARGS ?= --framework kubernetes github_actions secrets
RENOVATE_ARGS ?= --strict
TRIVY_SKIP_DIRS ?= .ansible,.venv

# Every tool runs in its own container, with no capabilities, as the caller's user. Checks see the
# repository read-only and without network; only the whitespace and end-of-file fixers may write to
# it. ONLINE is for a repository's own tools that need the network.
SANDBOX := docker run --rm --read-only --tmpfs /tmp --cap-drop ALL --security-opt no-new-privileges \
	--user $(shell id -u):$(shell id -g) --env HOME=/tmp --workdir /src
CHECK := $(SANDBOX) --network none --volume "$(CURDIR):/src:ro"
FIX := $(SANDBOX) --network none --volume "$(CURDIR):/src"
ONLINE := $(SANDBOX) --volume "$(CURDIR):/src:ro"
GIT_COMMON_DIR := $(shell git rev-parse --path-format=absolute --git-common-dir)
CHECK_GIT := $(CHECK) --volume "$(GIT_COMMON_DIR):$(GIT_COMMON_DIR):ro" --env GIT_INDEX_FILE

# With STAGED, which the commit hook sets, the checks read only the staged files.
ifdef STAGED
STAGED_FILES := $(shell git diff --cached --name-only --diff-filter=d)
TEXT := $(if $(STAGED_FILES),$(shell git grep -I --name-only --cached -e '' -- $(STAGED_FILES)))
else
TEXT := $(shell git grep -I --name-only --untracked -e '')
endif
FIXABLE := $(foreach file,$(TEXT),$(if $(findstring /testdata/,/$(file)),,$(file)))
YAML := $(filter %.yml %.yaml,$(TEXT))
MARKDOWN := $(filter-out CHANGELOG.md %/CHANGELOG.md,$(filter %.md,$(TEXT)))
CONTAINERFILES := $(filter Containerfile %/Containerfile,$(TEXT))

.DEFAULT_GOAL := lint
.PHONY: lint staged pre-commit hooks files actions secrets renovate markdown containers checkov trivy

lint: files actions secrets renovate markdown containers checkov trivy

# The fast part of lint that the staged files need.
staged: files secrets $(if $(MARKDOWN),markdown) $(if $(CONTAINERFILES),containers) \
	$(if $(filter .github/%,$(STAGED_FILES)),actions) \
	$(if $(filter renovate.json .github/renovate.json,$(STAGED_FILES)),renovate)

# pre-commit sets the unstaged changes aside, then .pre-commit-config.yaml calls make staged.
pre-commit:
	STAGED=1 uvx pre-commit@$(PRE_COMMIT_VERSION) run

hooks:
	git config core.hooksPath .githooks

files:
	$(CHECK_GIT) $(PRE_COMMIT_HOOKS) check-merge-conflict --assume-in-merge $(TEXT)
	$(CHECK) $(PRE_COMMIT_HOOKS) check-yaml --allow-multiple-documents $(YAML)
	$(FIX) $(PRE_COMMIT_HOOKS) end-of-file-fixer $(FIXABLE)
	$(FIX) $(PRE_COMMIT_HOOKS) trailing-whitespace-fixer $(FIXABLE)

actions:
	$(CHECK) $(ACTIONLINT)
	$(CHECK) $(WORKFLOW_RULES)
	$(CHECK) $(ZIZMOR) .

secrets:
ifdef PUSHED
	$(CHECK_GIT) $(GITLEAKS) git --redact --no-banner --log-opts="$(PUSHED) --not --remotes" .
else ifdef STAGED
	$(CHECK_GIT) $(GITLEAKS) git --redact --no-banner --pre-commit --staged .
else
	$(CHECK) $(GITLEAKS) dir --redact --no-banner .
endif

renovate:
	$(CHECK) $(RENOVATE_CONFIG_VALIDATOR) $(RENOVATE_ARGS)

markdown:
	$(CHECK) $(MARKDOWNLINT) $(MARKDOWN)

containers:
	for file in $(CONTAINERFILES); do $(CHECK) $(HADOLINT) --config .hadolint.yaml "$$file" || exit 1; done

checkov:
	$(CHECK) --env CKV_SKIP_PACKAGE_UPDATE_CHECK=true $(CHECKOV) --directory . $(CHECKOV_ARGS) \
		--quiet --compact --skip-download

trivy:
	$(CHECK) $(TRIVY) filesystem --scanners secret,misconfig --severity HIGH,CRITICAL --exit-code 1 \
		--skip-db-update --skip-check-update --offline-scan --skip-version-check --disable-telemetry \
		--skip-dirs $(TRIVY_SKIP_DIRS) --quiet .
