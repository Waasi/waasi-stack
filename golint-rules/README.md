# golint-rules

Analyzers that enforce how Go code is written, whatever the project's structure. The `orglint` command runs all of them. The [main README](../README.md#go-lint-rules) lists what each rule enforces.

For rules about a project's own structure, such as which package may import which, use [depguard](https://golangci-lint.run/docs/linters/configuration/#depguard) in `.golangci.yml`. See [Decisions](../README.md#decisions).

## Build your own linter

A tool for one kind of project can bundle these analyzers with its own:

```sh
go get github.com/waasi/wastack/golint-rules@latest
```

```go
package main

import (
	"golang.org/x/tools/go/analysis/multichecker"

	"github.com/waasi/wastack/golint-rules/pkgs/nocomment"
	"github.com/waasi/wastack/golint-rules/pkgs/nosleep"
)

func main() {
	multichecker.Main(
		nocomment.Analyzer,
		nosleep.Analyzer,
	)
}
```

Add your own analyzers to the same list. The tool runs directly (`yourlint ./...`) or through `go vet -vettool`. The analyzers have no settings.
