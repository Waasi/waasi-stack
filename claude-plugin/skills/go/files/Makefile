EDGES :=

.PHONY: lint

lint:
	@if [ -z "$$(find . -name '*.go' -not -path './vendor/*' -print -quit)" ]; then \
		echo "lint: no .go files yet, nothing to check"; \
	else \
		golangci-lint run ./... && go tool orglint -layout.edges=$(EDGES) ./...; \
	fi
