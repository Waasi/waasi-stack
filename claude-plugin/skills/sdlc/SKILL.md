---
name: sdlc
description: How to work in repos built with wastack. Use for any coding task (feature, bug fix, refactor, test, review feedback) in a repo that has a Makefile with lint and verify targets, a CLAUDE.md and a FEATURES.md. Covers restating the task, planning from evidence, fixing lint, verifying before done, and turning corrections into checks.
---

# Agent SDLC

Follow these steps in order for every coding task.

## 1. Restate the task

Before changing code, say in your own words what you will change and what done looks like. If anything is unclear, ask before you start.

## 2. Trace the code first

Read `CLAUDE.md` and the parts of `FEATURES.md` that relate to the task. Then, before your first edit, trace how the code works today and tell the user:

- the files and functions involved
- who calls them, and what the change means for each caller
- an existing example in the repo to follow, if there is one

If something looks odd, check the git history for why before you change it.

## 3. Plan from evidence

Base the plan on something concrete: a reproduction, a failing test or a prototype. Don't plan from guesses. For a bug, reproduce it first.

## 4. Fix lint at the root

`make lint` runs after every edit, and its errors come back to you. Fix the root cause before continuing. Never silence a rule, for example with `nolint` or `eslint-disable`, unless the user approves it.

## 5. Write code that needs no comments

Don't write comments in code, in any language, even if lint doesn't check for them. Express intent through names, types, small functions and tests. A non-obvious reason may stay as a `WHY: ...` note.

## 6. Verify before saying it's done

1. Run `make verify`.
2. Confirm that this run wrote its output to `evidence/`.
3. Summarize that evidence in your final message.

If `make verify` fails or writes no evidence, the work isn't done. Say so.

## 7. Get a review before pushing

1. Commit, then run `make lint` and `make verify`.
2. Run the `wastack:pr-reviewer` agent. Give it only the task as you restated it and the commit range, such as `origin/main...HEAD`. Wait for its report.
3. Tell the user the score, why, and the findings.
4. Fix every finding, minor ones included, then commit and run the review again. Repeat until it scores 5/5 with no findings. Never push before that: a hook blocks it.
5. If you think a finding is wrong, can't fix it, or still have findings after three reviews, stop and ask the user.
6. If a finding could happen again, propose a check for it (step 9).
7. Run `git push` as its own command. Put the summary, score, reason and diagram in the PR description.

## 8. Never bypass a check

Never commit with `--no-verify`. Never edit hooks or CI to get past a check. If a check looks wrong, tell the user.

Write each commit message as one line, `type(scope)!: description`, at most 72 characters, with no body or trailers, such as `feat(handlers): add user resource`.

## 9. Turn corrections into checks

When the user corrects you, fix the problem first. Then propose a check that would have caught it, using the strongest option that works:

1. A type or structure change that makes the mistake impossible
2. A setting in the linter the project already uses
3. A custom lint rule that `make lint` runs. In Go, write an analyzer: in `pkgs/<name>/`, run by a command in `cmd/`, if it's specific to this repo, or in `wastack/golint-rules` if every Go project should have it
4. A test

In the proposal:

- Ask whether the check is repo-specific or shared.
- Show what it catches and what it allows, with tests.
- Write an error message that says how to fix the root cause.

Add nothing until the user approves.

## 10. Keep FEATURES.md current

If `FEATURES.md` is missing something you used or built, propose an update.
