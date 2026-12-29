include tools.mk

SHELL := bash
.SHELLFLAGS := -o pipefail -c

# Every tool runs in its own container: no network, no capabilities, as the caller's user. Checks
# see the repository read-only; only the whitespace and end-of-file fixers may write to it.
SANDBOX := docker run --rm --network none --read-only --tmpfs /tmp --cap-drop ALL \
	--security-opt no-new-privileges --user $(shell id -u):$(shell id -g) --env HOME=/tmp --workdir /src
CHECK := $(SANDBOX) --volume "$(CURDIR):/src:ro"
FIX := $(SANDBOX) --volume "$(CURDIR):/src"

GIT_COMMON_DIR := $(shell git rev-parse --path-format=absolute --git-common-dir)
TEXT := $(shell git grep -I --name-only --untracked -e '')
YAML := $(filter %.yml %.yaml,$(TEXT))
MARKDOWN := $(filter-out CHANGELOG.md,$(filter %.md,$(TEXT)))
RENOVATE := $(filter renovate.json renovate/%.json,$(TEXT))
SCRIPTS := $(filter %.sh .githooks/%,$(TEXT))

.PHONY: lint test hooks files actions scripts secrets renovate markdown

lint: files actions scripts secrets renovate markdown

files:
	$(CHECK) --volume "$(GIT_COMMON_DIR):$(GIT_COMMON_DIR):ro" $(PRE_COMMIT_HOOKS) check-merge-conflict --assume-in-merge $(TEXT)
	$(CHECK) $(PRE_COMMIT_HOOKS) check-yaml $(YAML)
	$(FIX) $(PRE_COMMIT_HOOKS) end-of-file-fixer $(TEXT)
	$(FIX) $(PRE_COMMIT_HOOKS) trailing-whitespace-fixer $(TEXT)

actions:
	$(CHECK) $(ACTIONLINT)
	$(CHECK) $(WORKFLOW_RULES)
	$(CHECK) $(ZIZMOR) .

# shellcheck ships in the actionlint image.
scripts:
	$(CHECK) --entrypoint /usr/local/bin/shellcheck $(ACTIONLINT) $(SCRIPTS)

secrets:
ifdef PUSHED
	$(CHECK) --volume "$(GIT_COMMON_DIR):$(GIT_COMMON_DIR):ro" $(GITLEAKS) git --redact --no-banner \
		--log-opts="$(PUSHED) --not --remotes" .
else
	$(CHECK) $(GITLEAKS) dir --redact --no-banner .
endif

renovate:
	$(CHECK) $(RENOVATE_CONFIG_VALIDATOR) --strict --no-global $(RENOVATE)

markdown:
	$(CHECK) $(MARKDOWNLINT) $(MARKDOWN)

test:
	set -e; for test in tests/*-test.sh; do $$test; done

# Runs make lint on every pushed commit, in a temporary worktree, before the push.
hooks:
	git config core.hooksPath .githooks
