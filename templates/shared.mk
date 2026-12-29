# Copied from sessrumnir/shared-workflows: reads lint.mk at the commit that ci.yml pins.
SHARED := $(shell sed -nE 's|^ *uses: sessrumnir/shared-workflows/.*@([0-9a-f]{40}).*|\1|p' .github/workflows/ci.yml | sort -u)
ifneq ($(words $(SHARED)),1)
$(error .github/workflows/ci.yml must pin exactly one commit of shared-workflows)
endif

LINT_MK := $(or $(XDG_CACHE_HOME),$(HOME)/.cache)/sessrumnir/shared-workflows/$(SHARED)/lint.mk
$(LINT_MK):
	mkdir -p $(@D)
	curl --fail --silent --show-error --location --retry 3 --remove-on-error --output $@.$$$$ \
		"$(or $(GITHUB_RAW_MIRROR),https://raw.githubusercontent.com/)sessrumnir/shared-workflows/$(SHARED)/lint.mk" \
		&& mv $@.$$$$ $@ \
		|| { echo "Cannot download lint.mk of shared-workflows $(SHARED): no check runs without it" >&2; exit 1; }

include $(LINT_MK)
