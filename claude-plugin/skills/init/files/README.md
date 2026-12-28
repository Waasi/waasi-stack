# Project name

## Getting started

```sh
make setup
```

This turns on the pre-commit hook. Linting needs [golangci-lint](https://golangci-lint.run) v2.

## Commands

- `make lint`: runs golangci-lint and the shared waasi rules. List the folders at the repo root where outside input enters in `EDGES` in the Makefile, as `EDGES := <folder>,<folder>`.
- `make verify`: runs this project's `verify/verify.sh`
