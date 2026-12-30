# Changelog

## v0.6.0

Breaking: `orglint` no longer checks a project's architecture. It runs `nocomment` and `nosleep`, which are unchanged.

Removed:

- The `layout`, `contracts`, `deps` and `fileroles` analyzers, with `layout.SetEdges` and `deps.SetAllow`
- Their flags: `-layout.edges`, `-deps.allow`, and the ones that turn a rule on or off, such as `-layout=false`
- The `pkgs/utils` package, which only those analyzers used

To update a project:

1. In the `Makefile`, delete the `EDGES` line and run `go tool orglint ./...` without any of those flags. `orglint` stops with "flag provided but not defined" if one is left.
2. Update the module:

   ```sh
   go get -tool github.com/waasi/wastack/golint-rules/cmd/orglint@v0.6.0
   go mod tidy
   ```

A Renovate pull request only does step 2, so its lint fails until you add step 1 to it.

To keep a rule about imports, configure `depguard` in `.golangci.yml`. The [README](../README.md#decisions) has an example.

## v0.5.0

Breaking: the module moved from `github.com/waasi/waasi-stack/golint-rules` to `github.com/waasi/wastack/golint-rules`. The rules are unchanged. Versions up to v0.4.0 keep the old path.

- Update imports of the analyzer packages to the new path.
- In projects that run `orglint` as a tool, switch to the new path:

  ```sh
  go get -tool github.com/waasi/waasi-stack/golint-rules/cmd/orglint@none
  go get -tool github.com/waasi/wastack/golint-rules/cmd/orglint@latest
  go mod tidy
  ```

## v0.4.0

- `layout.SetEdges` and `deps.SetAllow`: new. Linters that bundle these analyzers can preset the edge folders and allowed `Deps` types in code. The flags still work and replace the presets.
- Error messages no longer mention command-line flags or `orglint`, so they read correctly in any linter.

## v0.3.0

Breaking: projects need to move folders to match the new layout.

- `layout`: `types/` and the edge folders now live at the module root. `pkgs/` holds `models`, `utils` and the implementations of external services. `types/` may import only `pkgs/models`, and `pkgs/models` may import only `pkgs/utils`.
- `contracts`: new. `types/` has no functions or methods, and its interfaces exchange types from `pkgs/models` instead of ones declared in `types/`.
- `deps`: checks the `Deps` struct in `types/` instead of `pkgs/types`.
- `fileroles`: covers every package outside `cmd/`, including `types/` and the edge folders.

## v0.2.0

- `layout`: main packages live in `cmd/<name>`, other code lives under `pkgs/`, and layers only import what they're allowed to. Set edge folders with `-layout.edges=<folder>,<folder>`.
- `fileroles`: under `pkgs/`, types, constants, errors, vars and `New` functions live in `types.go`, `constants.go`, `errors.go`, `vars.go` and `new.go`.
- `deps`: every field of the `Deps` struct in `pkgs/types` is an interface. Allow other types by name with `-deps.allow=Config`.
- The analyzer packages moved under `pkgs/`, so `golint-rules/nocomment` is now `golint-rules/pkgs/nocomment`. The path of `cmd/orglint` is unchanged.
