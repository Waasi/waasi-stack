package deps

import "golang.org/x/tools/go/analysis"

// Analyzer enforces that the Deps struct in pkgs/types holds only interfaces.
var Analyzer = &analysis.Analyzer{
	Name: "deps",
	Doc:  "enforces that every field of the Deps struct in pkgs/types is an interface",
	Run:  run,
}

var allow string
