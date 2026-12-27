# golint-rules

Analyzers that enforce how waasi Go projects are structured and written. The `orglint` command runs all of them. The [main README](../README.md#lint-rules) lists what each rule enforces.

## Build your own linter

A tool for one kind of project can bundle these analyzers with its settings preset, so its users don't pass any flags:

```sh
go get github.com/waasi/waasi-stack/golint-rules@latest
```

```go
package main

import (
	"golang.org/x/tools/go/analysis/multichecker"

	"github.com/waasi/waasi-stack/golint-rules/pkgs/contracts"
	"github.com/waasi/waasi-stack/golint-rules/pkgs/deps"
	"github.com/waasi/waasi-stack/golint-rules/pkgs/fileroles"
	"github.com/waasi/waasi-stack/golint-rules/pkgs/layout"
	"github.com/waasi/waasi-stack/golint-rules/pkgs/nocomment"
	"github.com/waasi/waasi-stack/golint-rules/pkgs/nosleep"
)

func main() {
	layout.SetEdges("inputs", "triggers")
	deps.SetAllow("Config")

	multichecker.Main(
		contracts.Analyzer,
		deps.Analyzer,
		fileroles.Analyzer,
		layout.Analyzer,
		nocomment.Analyzer,
		nosleep.Analyzer,
	)
}
```

Call the setters before `multichecker.Main`. Add your own analyzers to the same list. The tool runs directly (`yourlint ./...`) or through `go vet -vettool`.

## Settings

| Setting | In code | Flag | Default |
|---|---|---|---|
| Edge folders at the module root | `layout.SetEdges("a", "b")` | `-layout.edges=a,b` | none |
| Type names allowed as non-interface `Deps` fields | `deps.SetAllow("A", "B")` | `-deps.allow=A,B` | none |

A flag replaces the preset instead of adding to it. The other analyzers have no settings.
