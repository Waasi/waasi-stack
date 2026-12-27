# Project name

## Getting started

```sh
make setup
```

This turns on the pre-commit hook. Linting needs [golangci-lint](https://golangci-lint.run) v2.

## Commands

- `make lint`: runs golangci-lint and the shared waasi rules. List the edge folders at the repo root in `EDGES` in the Makefile, such as `EDGES := handlers,middleware,routers`.
- `make verify`: runs this project's `verify/verify.sh`
