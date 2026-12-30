---
name: sdlc
description: How to work in repos built with wastack. Use for any coding task (feature, bug fix, refactor, test, review feedback) in a repo that has a Makefile with lint and verify targets, a CLAUDE.md and a FEATURES.md. Covers restating the task, planning from evidence, raising hard-to-undo decisions, plan review, writing tests first, fixing lint, verifying before done, pre-push review, and turning corrections and repeated findings into checks.
allowed-tools: Bash(sh "${CLAUDE_PLUGIN_ROOT}/scripts/review.sh" quality), Bash(sh "${CLAUDE_PLUGIN_ROOT}/scripts/review.sh" decline *), Bash(sh "${CLAUDE_PLUGIN_ROOT}/scripts/review.sh" recurring), Bash(sh "${CLAUDE_PLUGIN_ROOT}/scripts/review.sh" settle *)
---

# Agent SDLC

Follow these steps in order for every coding task.

## 1. Restate the task

Before changing code, say in your own words what you will change and what done looks like. If anything is unclear, ask before you start.

## 2. Trace the code first

Read `CLAUDE.md`, including its "Lessons from review", the parts of `FEATURES.md` that relate to the task, and the records in `docs/decisions/`. If a record has no **Enforcement** line, offer once to add it as a separate change. Then, before your first edit, trace how the code works today and tell the user:

- the files and functions involved
- who calls them, and what the change means for each caller
- an existing example in the repo to follow, if there is one

If something looks odd, check the git history for why before you change it.

## 3. Plan, and get the plan reviewed

Your code will be judged by the quality bar, so print it, then plan and write to it:

```sh
sh "${CLAUDE_PLUGIN_ROOT}/scripts/review.sh" quality
```

Base the plan on something concrete: a reproduction, a failing test or a prototype. Don't plan from guesses. For a bug, reproduce it first. Write a short plan with:

- the approach, and the callers it affects
- edge cases: the inputs and states that could break each change, and how each is handled and tested
- the tests to add
- **Decisions**: every decision the quality bar leaves to the user, or "None". For each one, give two or three options, your recommendation and why, what would make it a regret later, such as "SQLite is fine until two machines need to write at once", and how it would be enforced. If a record in `docs/decisions/` already settles it, follow that record and name it. Don't reopen it without saying what changed
- for a large task, the steps to split it into. Commit and review each one on its own

Give the task and the plan to the `wastack:pr-reviewer` agent and ask for a plan review. Resolve every critical and major concern before your first edit. If you disagree with one, ask the user. This review doesn't replace the one in step 8.

Then, if the plan has decisions, show them to the user and stop. Don't write code that depends on one until they choose. Save each choice, and each one the task already stated, in `docs/decisions/` as `NNNN-<short-name>.md`, with the next free number: context, options considered, choice, why, what would make us revisit it, and **Enforcement**. Commit it with the code it's about.

**Enforcement** names the check that keeps the code to the decision, such as "`depguard` rule `models-no-database` in `.golangci.yml`". Add that check in the same change, with the first option that can express it:

1. A setting in a linter the project already uses:
   - **Go**: `depguard` in `.golangci.yml`, for which package may import what, and for banned or allowed dependencies. `pkg` matches the start of an import path, so list every package the decision covers, such as each database driver in `go.mod`

     ```yaml
     linters:
       enable:
         - depguard
       settings:
         depguard:
           rules:
             models-no-database:
               files:
                 - "**/pkgs/models/**"
               deny:
                 - pkg: database/sql
                   desc: "pkgs/models never imports the database driver. Move this to pkgs/store. See docs/decisions/0001."
                 - pkg: github.com/jackc/pgx
                   desc: "pkgs/models never imports the database driver. Move this to pkgs/store. See docs/decisions/0001."
     ```

   - **TypeScript**: `no-restricted-imports` in `eslint.config.js`. If a block already sets it for the same files, add to that block: a second one replaces the first. `eslint-plugin-boundaries` can express more, but it's a new dependency, so ask first
2. A custom lint rule, only if no setting can express it and the user agrees

Prove the check: for each thing it forbids, add a violation that compiles and see `make lint` fail with that rule's message. Then remove them and see `make lint` pass. If no check can catch the decision, as with most failure handling, scaling and design, write `review`: the pre-push review then checks the code against the record.

If a new decision comes up while you write the code, stop and raise it the same way.

## 4. Write the tests first

For every behavior you add or change, write a test, see it fail for the right reason, then write the code that makes it pass.

## 5. Fix lint at the root

`make lint` runs after every edit, and its errors come back to you. Fix the root cause before continuing. Never silence a rule, for example with `nolint` or `eslint-disable`, unless the user approves it.

## 6. Write code that needs no comments

Don't write comments in code, in any language, even if lint doesn't check for them. Express intent through names, types, small functions and tests. A non-obvious reason may stay as a `WHY: ...` note.

## 7. Verify before saying it's done

`make verify` runs the real program, so the user can trust that the work does what you say. It counts only for the commit it ran on.

1. Commit everything, then run `make verify`. If it changes tracked files, commit them and run it again.
2. Confirm that `evidence/.verified` says `result=verified` for the current commit, and that this run wrote its output to `evidence/`.
3. Summarize that evidence in your final message.

If `make verify` fails or writes no evidence, the work isn't done. Say so.

## 8. Get a review before pushing

1. Commit, then run `make lint` and `make verify`.
2. Check your own diff against the quality bar, above all where it touches existing code, and fix what you find.
3. Run the `wastack:pr-reviewer` agent. Give it only the task as you restated it and the full commit range, such as `origin/main...HEAD`. Wait for its report.
4. Tell the user the score, why, and the findings.
5. Fix every finding, minor ones included, in new commits. Don't amend or rebase: the review would start over.
6. If a finding is wrong, decline it with a reason that points to evidence:

   ```sh
   sh "${CLAUDE_PLUGIN_ROOT}/scripts/review.sh" decline 'path/file.go:12' 'The caller already validates this: handlers/user/new.go:14'
   ```

7. Run the review again, the same way. A hook gives the reviewer the previous report, the commits since and your declines, so it verifies those instead of starting over. Repeat until it scores 5/5 with nothing open. Then run `make verify` again if you committed since the last run. Never push before both: a hook blocks it.
8. Stop and ask the user if a decline is escalated, if you can't fix a finding, or if findings are still open after three reviews, verification rounds included. Don't argue an escalated decline again.
9. Look for repeated findings (step 11).
10. Run `git push` as its own command. Put the summary, score, reason, diagram, a summary of the `evidence/` output and every accepted decline with its reason in the PR description.

## 9. Never bypass a check

Never commit with `--no-verify`. Never edit hooks or CI to get past a check. If a check looks wrong, tell the user.

Write each commit message as one line, `type(scope)!: description`, at most 72 characters, with no body or trailers, such as `feat(handlers): add user resource`.

## 10. Turn corrections into checks

When the user corrects you, fix the problem first. Then propose a check that would have caught it, using the strongest option that works:

1. A type or structure change that makes the mistake impossible
2. A setting in the linter the project already uses
3. A custom lint rule that `make lint` runs. In Go, write an analyzer: in `pkgs/<name>/`, run by a command in `cmd/`, if it's specific to this repo, or in `wastack/golint-rules` if every Go project should have it and it's about how code is written, not how the app is structured
4. A test

In the proposal:

- Ask whether the check is repo-specific or shared.
- Show what it catches and what it allows, with tests.
- Write an error message that says how to fix the root cause.

Add nothing until the user approves.

## 11. Learn from repeated findings

After each review, list the categories found in at least 3 reviews in this repo:

```sh
sh "${CLAUDE_PLUGIN_ROOT}/scripts/review.sh" recurring
```

For each category, read the findings it lists and find what they share. Skip it if a check or lesson already covers it.

- **If a tool can catch it**, propose a check, as in step 10.
- **If it takes judgment**, propose one line with an example for "Lessons from review" in `CLAUDE.md`. If a check now covers an old lesson, propose removing that lesson.

Add nothing until the user approves. Once they approve or reject a proposal, run the same script with `settle <category>`, so only later findings count.

## 12. Keep FEATURES.md current

If `FEATURES.md` is missing something you used or built, propose an update.
