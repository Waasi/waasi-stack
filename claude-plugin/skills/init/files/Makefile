.PHONY: setup lint verify

setup:
	chmod +x .githooks/*
	git config core.hooksPath .githooks

lint:
	@echo "lint: no linter set up yet, nothing was checked"

verify:
	@if [ -f verify/verify.sh ]; then \
		./verify/verify.sh; \
	else \
		echo "verify/verify.sh not found: write verify/verify.sh for this project" >&2; \
		exit 1; \
	fi
