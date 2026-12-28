EDGES :=

.PHONY: setup lint verify

setup:
	chmod +x .githooks/*
	git config core.hooksPath .githooks

lint:
	@if [ -z "$$(find . -name '*.go' -not -path './vendor/*' -print -quit)" ]; then \
		echo "lint: no .go files yet, nothing to check"; \
	else \
		golangci-lint run ./... && go tool orglint -layout.edges=$(EDGES) ./...; \
	fi

verify:
	@if [ -f verify/verify.sh ]; then \
		./verify/verify.sh; \
	else \
		echo "verify/verify.sh not found: write verify/verify.sh for this project" >&2; \
		exit 1; \
	fi
