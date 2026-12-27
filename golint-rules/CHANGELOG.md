# Changelog

## v0.2.0

- `layout`: main packages live in `cmd/<name>`, other code lives under `pkgs/`, and layers only import what they're allowed to. Set edge folders with `-layout.edges=handlers,middleware,routers`.
- `fileroles`: under `pkgs/`, types, constants, errors, vars and `New` functions live in `types.go`, `constants.go`, `errors.go`, `vars.go` and `new.go`.
- `deps`: every field of the `Deps` struct in `pkgs/types` is an interface. Allow other types by name with `-deps.allow=Config`.
- The analyzer packages moved under `pkgs/`, so `golint-rules/nocomment` is now `golint-rules/pkgs/nocomment`. The path of `cmd/orglint` is unchanged.
