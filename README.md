# waasi-stack

A starting point for Go projects that are built with AI coding agents. It gives every project the same structure, lint rules, CI and agent instructions, so mistakes are caught by checks instead of by review.

> [!WARNING]
> This project is experimental. The structure, lint rules and setup can change in breaking ways between versions, so read the [changelog](golint-rules/CHANGELOG.md) before you update.

| Folder | What it is |
|---|---|
| [`golint-rules/`](golint-rules) | Shared lint rules, run with the `orglint` command |
| [`claude-plugin/`](claude-plugin) | The `waasi` plugin for Claude Code: a lint hook, and the `/waasi:init` and `/waasi:sdlc` skills |
| [`.github/workflows/go-ci.yml`](.github/workflows/go-ci.yml) | The CI workflow that projects call |

## Set up a project

You need Go 1.27.5 or later, `make`, [golangci-lint](https://golangci-lint.run) v2.16.0 or later, and [Claude Code](https://claude.com/claude-code).

For a new project, start with an empty module:

```sh
mkdir <project> && cd <project>
git init -b main
go mod init github.com/<you>/<project>
```

Then, in a new or existing project, install the plugin:

```sh
claude plugin marketplace add waasi/waasi-stack
claude plugin install waasi@waasi-stack --scope project
```

Open Claude Code in the project and run `/waasi:init`. It adds the lint rules, git hooks, CI workflow and agent instructions. It merges files you already have instead of replacing them, and it doesn't commit anything, so you can review the changes first.

Then make it yours:

1. Write `verify/verify.sh`, make it executable, and have it save its output to `evidence/`. CI fails without it.
2. Check the Layout section of `CLAUDE.md` and replace the example in `FEATURES.md`.
3. Require the CI check in GitHub's branch protection. Local hooks can be skipped, so CI is the real gate.
4. Turn on [Renovate](https://docs.renovatebot.com) to get rule updates as pull requests.

After cloning a project that's already set up, run `make setup` to turn on its git hooks.

## Project structure

```text
cmd/<name>/       main packages, which build Deps and wire everything together
types/            the Deps struct and the interfaces the app depends on
<edge folders>/   where outside input enters, named by each project
pkgs/models/      the app's data and business rules
pkgs/utils/       generic helpers
pkgs/<service>/   implementations of the interfaces in types/
```

List the edge folders in the project's Makefile, as `EDGES := <folder>,<folder>`. There are none by default.

| Package | May import |
|---|---|
| `cmd/` | anything |
| Edge folders | `types/`, `pkgs/models`, `pkgs/utils`, other edge folders |
| `pkgs/<service>` | `types/`, `pkgs/models`, `pkgs/utils` |
| `types/` | `pkgs/models` |
| `pkgs/models` | `pkgs/utils` |
| `pkgs/utils` | nothing else in the project |

## Lint rules

`make lint` runs golangci-lint, then `orglint` with these rules:

| Rule | What it enforces |
|---|---|
| `layout` | The structure and imports above |
| `contracts` | `types/` has no functions, and its interfaces exchange types from `pkgs/models` |
| `deps` | Every field of the `Deps` struct in `types/` is an interface. Exceptions: `-deps.allow=<type>,<type>` |
| `fileroles` | Outside `cmd/`, types, constants, errors, other vars and `New` functions go in `types.go`, `constants.go`, `errors.go`, `vars.go` and `new.go` |
| `nocomment` | No comments except godoc, tool directives and `// WHY: <reason>` notes. Test files are skipped |
| `nosleep` | No `time.Sleep`, and no bare `<-time.After(...)` used as a sleep |

Each message says how to fix the problem. See the [changelog](golint-rules/CHANGELOG.md) for what changed in each version.

## Working with agents

Projects enable the `waasi` plugin in `.claude/settings.json`. If Claude Code doesn't load it, install it from the project folder:

```sh
claude plugin marketplace add waasi/waasi-stack
claude plugin install waasi@waasi-stack --scope project
```

The plugin does three things:

- **Sets up projects** with `/waasi:init`.
- **Lints after every edit** and sends any errors back to the agent.
- **Adds the `/waasi:sdlc` skill**, which has agents restate the task, plan from evidence, fix lint at the root, and run `make verify` before they say work is done.

When an agent gets something wrong, correct it and ask for a check that would have caught it. It should propose one and wait for your approval. Checks for one project stay in that project. Checks for every project go in `golint-rules/`.

## Change this repo

Test the lint rules, which must also pass their own checks:

```sh
cd golint-rules
go test ./...
go run ./cmd/orglint ./...
```

Validate the plugin from the repo root:

```sh
claude plugin validate ./claude-plugin
```

Each part is released separately:

| Part | How to release it |
|---|---|
| Lint rules | Add a changelog entry, then tag `golint-rules/vX.Y.Z` |
| Plugin | Raise `version` in `claude-plugin/.claude-plugin/plugin.json` and push to `main`. Projects that are already set up keep their files |
| CI workflow | Move the `v1` tag. This changes CI for every project at once |

Never move a `golint-rules` tag once it's pushed, because Go caches module versions. Release a new version instead.

## License

[MIT](LICENSE)
