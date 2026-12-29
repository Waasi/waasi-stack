.PHONY: lint test

lint:
	npx eslint --max-warnings 0 .
	npx tsc --noEmit
	npx prettier --check .
	npx expo install --check

test:
	npx jest --passWithNoTests
