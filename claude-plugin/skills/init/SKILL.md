---
name: init
description: Add the waasi stack to a Go project, new or existing. Sets up lint rules, git hooks, CI, Claude Code settings and agent instructions.
disable-model-invocation: true
allowed-tools: Bash(sh "${CLAUDE_SKILL_DIR}/scripts/copy-files.sh")
---

# Add the waasi stack to this project

Follow these steps in order. Don't commit anything. Don't change the project's Go code.

## 1. Check the project

- It must be a git repository. If it isn't, stop and tell the user to run `git init`.
- It must be a Go project, with a `go.mod` at the repository root. If there isn't one, change nothing and stop:
  - **The repository is empty, or has Go files**: tell the user to run `go mod init <module>`, then `/waasi:init` again.
  - **`go.mod` is in a subfolder**: say where it is, and that the stack only supports a module at the root.
  - **It's a project in another language**: say that the stack only supports Go. Don't suggest `go mod init`.
- Run `git status --short`. If there are uncommitted changes, tell the user and ask whether to continue, so they can tell your changes from theirs.
- Run `git config core.hooksPath` and look for hooks in `.git/hooks` that don't end in `.sample`. If the project already has its own hooks, ask before replacing them.
- Read the project's `Makefile`, `CLAUDE.md` and CI workflows, if it has them, and look at its folders.

## 2. Add the lint command

```sh
go get -tool github.com/waasi/waasi-stack/golint-rules/cmd/orglint@latest
```

Skip this if `go.mod` already lists `orglint` as a tool.

## 3. Copy the files

```sh
sh "${CLAUDE_SKILL_DIR}/scripts/copy-files.sh"
```

It creates the files the project doesn't have and never changes one that exists. It prints `created`, `same` or `merge` for each file, and our version of each one marked `merge`.

## 4. Merge the files marked `merge`

Compare each one with our version, which the script printed. Add what's missing and keep everything the project already has. If the two conflict, ask the user. If nothing is missing, leave the file alone.

- **`Makefile`**: keep every target. Add our `setup`, `lint` and `verify` exactly as printed if they're missing. If `lint` exists, keep its commands and add the `orglint` one.
- **`.gitignore`**: add the missing lines.
- **`CLAUDE.md`**: add the missing rules. Don't repeat a rule the project already states in other words.
- **`.claude/settings.json`**: add the missing keys and list entries.
- **`.golangci.yml`**: keep the project's settings and enable the missing linters.
- **`.githooks/`**: keep what the project's hooks do and add our checks.
- **`.github/workflows/ci.yml`**: keep the project's jobs and add ours, with its `pull_request` types.
- **`renovate.json`**: add our package rule.
- **`README.md`**: add only the setup and command notes that are missing.
- **`FEATURES.md`**: keep it as it is.

## 5. Set the layout rule

`orglint` expects Go code under `cmd/`, `types/` and `pkgs/`. Pick the case that fits:

- **The project's own linter already checks its folder layout**: run `orglint` with `-layout=false`, and remove `EDGES` from the `Makefile`.
- **There is Go code in other folders at the root**: ask the user whether those folders are where outside input enters. List the ones they confirm in `EDGES`, separated by commas. Don't decide this yourself.
- **Otherwise**: leave `EDGES` empty.

## 6. Describe the project

If `CLAUDE.md` still has the Layout placeholder, replace it with one line per main folder, based on what's there. If the project has no code yet, leave the placeholder. Put the project's name in `README.md` if it was just created.

## 7. Turn on the hooks and lint

Run `make setup`, then `make lint`.

If `make lint` reports problems in code that was already there, don't fix them and don't loosen the rules. Count them by rule, tell the user, and ask how to proceed. Mention that the pre-commit hook blocks commits until lint passes.

## 8. Report

Tell the user:

- which files you created, which you merged and what you added to each
- whether `make lint` passes
- what's left for them: if there's no `verify/verify.sh`, CI fails until there is one, so offer to write it with them. It must run the real program and save its output to `evidence/`. They should also require the CI check in GitHub's branch protection, and replace the example in `FEATURES.md`.
