---
name: init
description: Add wastack to a project in any language, new or existing. Sets up git hooks, lint and verify commands, a commit check in CI, Claude Code settings and agent instructions.
disable-model-invocation: true
allowed-tools: Bash(sh "${CLAUDE_PLUGIN_ROOT}/scripts/copy-files.sh" init), Skill(wastack:go), Skill(wastack:rn)
---

# Add wastack to this project

Follow these steps in order. Don't commit anything. Don't change the project's source code.

## 1. Check the project

- It must be a git repository. If it isn't, stop and tell the user to run `git init`.
- Run `git status --short`. If there are uncommitted changes, tell the user and ask whether to continue, so they can tell your changes from theirs.
- Run `git config core.hooksPath` and look for hooks in `.git/hooks` that don't end in `.sample`. If the project already has its own hooks, ask before replacing them.
- Read the project's `Makefile`, `CLAUDE.md`, package scripts and CI workflows, if it has them. Find its language and the command it uses to lint.

## 2. Copy the files

```sh
sh "${CLAUDE_PLUGIN_ROOT}/scripts/copy-files.sh" init
```

It creates the files the project doesn't have and never changes one that exists. It prints `created`, `same` or `merge` for each file, and our version of each one marked `merge`.

## 3. Merge the files marked `merge`

Compare each one with our version, which the script printed. Add what's missing and keep everything the project already has. If the two conflict, ask the user. If nothing is missing, leave the file alone.

- **`Makefile`**: keep every target. Add our `setup`, `lint` and `verify` exactly as printed if they're missing. If `verify` runs `verify/verify.sh` but doesn't write `evidence/.verified`, replace it with ours, keeping any other commands it runs: Claude Code can't push without that file.
- **`.gitignore`**: add the missing lines.
- **`CLAUDE.md`**: add the missing rules. Don't repeat a rule the project already states in other words. If it says to attach the `evidence/` output to PRs, replace that with our rule.
- **`.claude/settings.json`**: add the missing keys and list entries.
- **`.githooks/`**: keep what the project's hooks do and add our checks.
- **`.github/workflows/commits.yml`**: keep the project's jobs and add ours, with its `pull_request` types.
- **`README.md`**: add only the setup and command notes that are missing.
- **`FEATURES.md`**: keep it as it is.

## 4. Connect lint and CI

- If `make lint` still prints "no linter set up yet" and the project has a lint command, make `lint` run that command.
- If the project has no linter, leave the message there and tell the user. Offer to help choose one. Don't pick one yourself.
- If the project has a CI workflow, make sure it runs `make lint` after it installs its tools, without running the same lint command twice. Don't add `make verify`: it's a check to run locally before pushing, and CI is for lint and tests. If `verify/verify.sh` exists and works without a person or a device, offer it as an extra, such as on merge to `main` or nightly. If the project has no CI workflow, tell the user that only commit messages are checked in CI.

## 5. Describe the project

If `CLAUDE.md` still has the Layout placeholder, replace it with one line per main folder, based on what's there. If the project has no code yet, leave the placeholder. Put the project's name in `README.md` if it was just created.

## 6. Turn on the hooks and lint

Run `make setup`, then `make lint`.

If `make lint` reports problems in code that was already there, don't fix them and don't loosen the rules. Count them by rule, tell the user, and ask how to proceed. Mention that the pre-commit hook blocks commits until lint passes.

## 7. Report

Tell the user:

- which files you created, which you merged and what you added to each
- what `make lint` runs, and whether it passes
- what's left for them: if there's no `verify/verify.sh`, `make verify` fails until there is one, so offer to write it with them. It must run the real program, print what it checked and why anything failed, and save its output to `evidence/`. Without it, Claude Code can still push, with a note that nothing was verified. They should also require the CI checks in GitHub's branch protection, and replace the example in `FEATURES.md`.

## 8. Offer the parts for its language

**Go**: only if there's a `go.mod` at the repository root and it doesn't list `orglint` as a tool, ask once: "This is a Go project. Add the Go lint rules and CI too? (recommended)" On yes, use the `wastack:go` skill. On no, say they can run `/wastack:go` later, and stop.

**Expo**: only if `package.json` at the repository root depends on `expo` and there's no `eslint/rules/no-comments.js`, ask once: "This is an Expo project. Add the React Native lint rules, tests and conventions too? (recommended)" On yes, use the `wastack:rn` skill. On no, say they can run `/wastack:rn` later, and stop.
