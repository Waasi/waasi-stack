---
name: go
description: Add the wastack Go lint rules, golangci-lint settings, Renovate and Go CI workflow to a project already set up with /wastack:init. Use only when the user asks for it or accepts the offer at the end of /wastack:init.
allowed-tools: Bash(sh "${CLAUDE_PLUGIN_ROOT}/scripts/copy-files.sh" go)
---

# Add the Go parts of wastack

Follow these steps in order. Don't commit anything. Don't change the project's Go code.

## 1. Check the project

- There must be a `go.mod` at the repository root. If there isn't, change nothing and stop. If it's in a subfolder, say where, and that these rules only support a module at the root. If the project will be a Go project, tell the user to run `go mod init <module>` first.
- The project must already have the general parts: a `Makefile` with a `setup` target, and `.githooks/`. If it doesn't, change nothing, tell the user to run `/wastack:init` first, and stop.

## 2. Add the lint command

```sh
go get -tool github.com/waasi/wastack/golint-rules/cmd/orglint@latest
```

Skip this if `go.mod` already lists `orglint` as a tool.

## 3. Copy the files

```sh
sh "${CLAUDE_PLUGIN_ROOT}/scripts/copy-files.sh" go
```

It creates the files the project doesn't have and never changes one that exists. It prints `created`, `same` or `merge` for each file, and our version of each one marked `merge`.

## 4. Merge the files marked `merge`

Compare each one with our version, which the script printed. Add what's missing and keep everything the project already has. If the two conflict, ask the user. If nothing is missing, leave the file alone.

- **`Makefile`**: keep every target. If `lint` only prints "no linter set up yet", replace it with ours. Otherwise keep its commands and add the `golangci-lint` and `orglint` ones that are missing. Add `EDGES` at the top.
- **`.gitignore`**: add the missing lines.
- **`.golangci.yml`**: keep the project's settings and enable the missing linters.
- **`.github/workflows/ci.yml`**: keep the project's jobs and add ours. If one of its jobs already runs both `make lint` and `go test`, ask which one to keep. If it calls `go-ci.yml@v1`, offer to move it to `@v2`, which runs lint and `go test`, and runs `make verify` only with `run-verify: true`.
- **`renovate.json`**: add our package rule.

## 5. Set the layout rule

`orglint` expects Go code under `cmd/`, `types/` and `pkgs/`. Pick the case that fits:

- **The project's own linter already checks its folder layout**: run `orglint` with `-layout=false`, and remove `EDGES` from the `Makefile`.
- **There is Go code in other folders at the root**: ask the user whether those folders are where outside input enters. List the ones they confirm in `EDGES`, separated by commas. Don't decide this yourself.
- **Otherwise**: leave `EDGES` empty.

## 6. Update the notes

- In `CLAUDE.md`, add "Enforced by lint." to the rule about comments.
- In `README.md`, say that linting needs [golangci-lint](https://golangci-lint.run) v2, and what `make lint` now runs. If the `Makefile` has `EDGES`, explain it: the folders at the repo root where outside input enters, separated by commas.

## 7. Lint

Run `make lint`.

If it reports problems in code that was already there, don't fix them and don't loosen the rules. Count them by rule, tell the user, and ask how to proceed. Mention that the pre-commit hook blocks commits until lint passes.

## 8. Report

Tell the user which files you created, which you merged and what you added to each, how the layout rule is set, and whether `make lint` passes. Say that CI runs `make lint` and `go test ./...`, and that `run-verify: true` in `ci.yml` adds `make verify`.
