SHELL := bash
.SHELLFLAGS := -o pipefail -c

RENOVATE_ARGS = --strict --no-global $(wildcard renovate.json renovate/*.json)

include lint.mk

SCRIPTS := $(filter %.sh .githooks/%,$(TEXT))

.PHONY: scripts test

lint: scripts

staged: $(if $(SCRIPTS),scripts) $(if $(filter renovate/%.json,$(STAGED_FILES)),renovate)

# shellcheck ships in the actionlint image.
scripts:
	$(CHECK) --entrypoint /usr/local/bin/shellcheck $(ACTIONLINT) $(SCRIPTS)

test:
	set -e; for test in tests/*-test.sh; do $$test; done
