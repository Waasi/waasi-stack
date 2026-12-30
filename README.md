# wastack

Configs and skills for projects that are built with AI coding agents. It gives every project the same git hooks, checks and agent instructions, so mistakes are caught by checks instead of by review. Go projects can also add shared lint rules and CI. wastack doesn't decide how a Go app is structured: [each project does](#decisions). Expo projects can add lint rules, tests and conventions for React Native.

> [!WARNING]
> This project is experimental. The lint rules and setup can change in breaking ways between versions, so read the [changelog](golint-rules/CHANGELOG.md) before you update.

| Folder | What it is |
|---|---|
| [`golint-rules/`](golint-rules) | Shared Go lint rules, run with the `orglint` command |
| [`claude-plugin/`](claude-plugin) | The `wastack` plugin for Claude Code: a lint hook, pre-push verification and review, and the `/wastack:init`, `/wastack:go`, `/wastack:rn` and `/wastack:sdlc` skills |
| [`.github/workflows/commit-check.yml`](.github/workflows/commit-check.yml) | The CI workflow that checks commit messages and PR titles, in any project |
| [`.github/workflows/go-ci.yml`](.github/workflows/go-ci.yml) | The CI workflow that lints and tests Go projects |

## Set up a project

You need `git`, `make`, [jq](https://jqlang.org) and [Claude Code](https://claude.com/claude-code). The Go parts also need Go 1.27.5 or later and [golangci-lint](https://golangci-lint.run) v2.16.0 or later. The React Native parts need [Node.js](https://nodejs.org), and `make verify` needs the [Maestro CLI](https://docs.maestro.dev/maestro-cli) with a running simulator or emulator.

In a new or existing git repository, install the plugin. For a new Go project, run `go mod init` first.

```sh
claude plugin marketplace add waasi/wastack
claude plugin install wastack@wastack --scope project
```

Open Claude Code in the project and run `/wastack:init`. It adds git hooks, `make lint` and `make verify`, a commit check in CI, and agent instructions. `make lint` runs the linter your project already uses. Init merges files you already have instead of replacing them, and it doesn't commit anything, so you can review the changes first.

In a Go project, it then offers the Go parts: the lint rules, golangci-lint and Renovate settings, and the Go CI workflow. You can also add them later with `/wastack:go`.

In an [Expo](https://expo.dev) project, it offers the [React Native parts](#react-native-projects). You can also add them later with `/wastack:rn`.

Then make it yours:

1. Write `verify/verify.sh` and make it executable. See [Verify](#verify).
2. Check the Layout section of `CLAUDE.md` and replace the example in `FEATURES.md`.
3. Require the CI checks in GitHub's branch protection. Local hooks can be skipped, so CI is the real gate.
4. In a Go project, turn on [Renovate](https://docs.renovatebot.com) to get rule updates as pull requests.

After cloning a project that's already set up, run `make setup` to turn on its git hooks.

### Verify

`make verify` is how an agent shows you that it ran the real program and it works. It runs on your machine, before the pull request. CI catches regressions with lint and tests instead.

You write `verify/verify.sh`. It must run the real program, **print** what it checked and why anything failed, and save its output to `evidence/`, which git ignores. For example:

```sh
#!/bin/sh
set -u
cd "$(dirname "$0")/.."
mkdir -p evidence
failed=0

check() {
	name=$1 want_status=$2 want_text=$3
	shift 3
	"$@" >"evidence/$name.log" 2>&1
	status=$?
	if [ "$status" -eq "$want_status" ] && grep -qF -- "$want_text" "evidence/$name.log"; then
		echo "ok    $name"
	else
		echo "FAIL  $name: wanted exit $want_status with '$want_text', got exit $status with:"
		cat "evidence/$name.log"
		failed=1
	fi
}

check version 0 'v1.' go run ./cmd/app --version
check unknown-command 1 'unknown command' go run ./cmd/app nope

exit "$failed"
```

`make verify` then writes `evidence/.verified` with the commit, the exit status, the time, and whether there were uncommitted changes. Claude Code can only push the commit that is checked out, and only if it passed with everything committed. The push must be its own command, with only common options. This catches an agent's mistakes. It isn't a security boundary: a script or a Git alias can still push. If there's no `verify/verify.sh`, it can push, but says that nothing was verified. Pushing from your own terminal isn't affected.

A project set up before plugin 0.7.0 has a `verify` target that doesn't write that file, so Claude Code can't push from it until you run `/wastack:init` again.

### Go CI versions

`go-ci.yml@v2` runs `make lint` and `go test ./...`. It runs `make verify` only if you ask for it, for example on merges to `main`:

```yaml
jobs:
  ci:
    uses: waasi/wastack/.github/workflows/go-ci.yml@v2
    with:
      run-verify: ${{ github.event_name == 'push' }}
```

For a nightly run, add a `schedule` trigger and compare with `'schedule'` instead. `@v1` still runs `make verify` every time, doesn't run `go test`, and uploads `evidence/`.

### Decisions

Agents ask you before they make a decision that's hard to undo: storage, new dependencies, architecture, infrastructure, scaling and failure handling. They give options, a recommendation and what would make it a regret later. Each choice you approve is saved in `docs/decisions/`, and the pre-push review blocks code that makes such a decision without a record.

Each record has an **Enforcement** line. If a check can catch code that breaks the decision, the agent adds it in the same change and names it there. It configures the project's linter first: `depguard` in Go, or `no-restricted-imports` in TypeScript. For example, this fails `make lint` when `pkgs/models` imports the database driver:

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

It only writes a custom rule if no setting can express the decision and you agree. Decisions no check can catch, such as how failures are handled, say `review`, and the pre-push review checks the code against them.

### Moving from waasi-stack

This project used to be called `waasi-stack`. In a project that used the old name:

1. In `.github/workflows/`, call `waasi/wastack` instead of `waasi/waasi-stack`. GitHub doesn't redirect workflow calls, so CI fails until you do.
2. Add `.github/workflows/commits.yml` from [the init files](claude-plugin/skills/init/files/.github/workflows/commits.yml). `go-ci.yml` no longer checks commit messages.
3. In `.claude/settings.json`, rename the marketplace and plugin to `wastack` and `wastack@wastack`, and the repo to `waasi/wastack`.
4. In a Go project, switch `orglint` to its new path, as shown in the [changelog](golint-rules/CHANGELOG.md), and update the package name in `renovate.json`.

## Go lint rules

`make lint` runs golangci-lint, then `orglint` with these rules:

| Rule | What it enforces |
|---|---|
| `nocomment` | No comments except godoc, tool directives and `// WHY: <reason>` notes. Test files are skipped |
| `nosleep` | No `time.Sleep`, and no bare `<-time.After(...)` used as a sleep |

Each message says how to fix the problem. These rules are about how code is written, so they fit any project structure. Versions before v0.6.0 also enforced one structure. See the [changelog](golint-rules/CHANGELOG.md) for what changed in each version.

## React Native projects

`/wastack:rn` sets up an Expo project that uses Expo Router, TanStack Query, Clerk and NativeWind. It adds the tools and conventions, and doesn't install those libraries.

| Command | What it runs |
|---|---|
| `make lint` | ESLint, `tsc`, a Prettier check, and Expo's check for package versions |
| `make test` | Jest, with React Native Testing Library |
| `make verify` | A development build on a simulator or emulator, then every [Maestro](https://maestro.dev) flow in `.maestro/`. Screenshots and recordings go to `evidence/` |

It adds no CI workflow. Run `make lint` and `make test` in your own.

On top of the usual ESLint plugins, lint enforces:

- Features import each other only through their index file, and routes don't import API clients or TanStack Query.
- `fetch` is only used in `src/lib/api/`, and lists in a `ScrollView` are virtualized.
- Query keys come from a key factory.
- No comments, except `WHY:` notes, ESLint directives and `@ts-expect-error` with a reason. Test files are skipped.

The last two are rule files copied into `eslint/rules/`. Run `/wastack:rn` again to compare them with the latest version. The other conventions are in the project's `CLAUDE.md`.

## Working with agents

Projects enable the `wastack` plugin in `.claude/settings.json`. If Claude Code doesn't load it, install it from the project folder:

```sh
claude plugin marketplace add waasi/wastack
claude plugin install wastack@wastack --scope project
```

The plugin does six things:

- **Sets up projects** with `/wastack:init`, `/wastack:go` and `/wastack:rn`.
- **Lints after every edit** and sends any errors back to the agent. It lints the repository that contains the edited file, including one added with `/add-dir`. Claude Code doesn't load an added directory's `CLAUDE.md` unless you set `CLAUDE_CODE_ADDITIONAL_DIRECTORIES_CLAUDE_MD=1`.
- **Requires verification before agents push.** `git push` from Claude Code is blocked until [`make verify`](#verify) passes on the latest commit.
- **Requires a review before agents push.** A separate `pr-reviewer` agent, which can't edit files, reviews the commits and gives a score, the reason for it and any findings. `git push` from Claude Code is blocked until a review of the latest commit has nothing open. Later rounds verify the fixes instead of starting over, and the agent can decline a finding with evidence, which the reviewer accepts or escalates to you. Pushing from your own terminal isn't affected. This needs [jq](https://jqlang.org).
- **Adds the `/wastack:sdlc` skill**, which has agents restate the task, raise hard-to-undo decisions, get their plan reviewed, write tests first, fix lint at the root, and run `make verify` before they say work is done.
- **Learns from reviews.** When the same category of finding appears in 3 reviews, the agent proposes a check, or a line in `CLAUDE.md` if no check can catch it. Set `WASTACK_RECURRING_REVIEWS` to change the 3.

The agent and the reviewer share one [quality bar](claude-plugin/skills/sdlc/quality.md).

When an agent gets something wrong, correct it and ask for a check that would have caught it. It should propose one and wait for your approval. Checks for one project stay in that project. Checks on how Go code is written, for every project, go in `golint-rules/`.

## Change this repo

Test the lint rules, which must also pass their own checks:

```sh
cd golint-rules
go test ./...
go run ./cmd/orglint ./...
```

Test the hooks and the React Native `verify.sh`, and validate the plugin, from the repo root:

```sh
sh tests/lint_after_edit_test.sh
sh tests/review_test.sh
sh tests/rn_verify_test.sh
claude plugin validate ./claude-plugin
```

Each part is released separately:

| Part | How to release it |
|---|---|
| Lint rules | Add a changelog entry, then tag `golint-rules/vX.Y.Z` |
| Plugin | Raise `version` in `claude-plugin/.claude-plugin/plugin.json` and push to `main`. Projects that are already set up keep their files |
| CI workflows | Move the `v2` tag. This changes CI for every project on it at once. Leave `v1` where it is |

Never move a `golint-rules` tag once it's pushed, because Go caches module versions. Release a new version instead.

## Acknowledgements

wastack is heavily inspired by [pstack](https://github.com/cursor/plugins/tree/main/pstack), [poteto](https://x.com/poteto)'s set of skills for doing rigorous engineering work with AI agents.

## License

[MIT](LICENSE)
