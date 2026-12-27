package contracts

import "golang.org/x/tools/go/analysis"

// Analyzer enforces that types/ declares contracts, not behaviour or entities.
var Analyzer = &analysis.Analyzer{
	Name: "contracts",
	Doc:  "enforces that types/ has no functions and that its interfaces exchange types from pkgs/models",
	Run:  run,
}
