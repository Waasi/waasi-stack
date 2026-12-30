.PHONY: setup lint verify

setup:
	chmod +x .githooks/*
	git config core.hooksPath .githooks

lint:
	@echo "lint: no linter set up yet, nothing was checked"

verify:
	@if [ ! -f verify/verify.sh ]; then \
		echo "verify/verify.sh not found: write verify/verify.sh for this project" >&2; \
		exit 1; \
	fi; \
	commit=$$(git rev-parse HEAD); \
	changes=$$(git status --porcelain); \
	mkdir -p evidence; \
	echo "result=running" >evidence/.verified; \
	./verify/verify.sh; \
	status=$$?; \
	[ -n "$$changes" ] || changes=$$(git status --porcelain); \
	[ "$$commit" = "$$(git rev-parse HEAD)" ] || changes="HEAD moved during the run"; \
	if [ -n "$$changes" ]; then dirty=yes; else dirty=no; fi; \
	if [ "$$status$$dirty" = 0no ]; then result=verified; else result=not-verified; fi; \
	mkdir -p evidence; \
	printf 'result=%s\ncommit=%s\nstatus=%s\ndirty=%s\ntime=%s\n' \
		"$$result" "$$commit" "$$status" "$$dirty" "$$(date -u +%Y-%m-%dT%H:%M:%SZ)" >evidence/.verified; \
	if [ "$$dirty" = yes ]; then \
		printf 'verify: this run does not count as verified, because of uncommitted changes. Commit them and run it again.\n%s\n' "$$changes" >&2; \
	fi; \
	exit "$$status"
