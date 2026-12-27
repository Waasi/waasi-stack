package layout

import "golang.org/x/tools/go/analysis"

// Analyzer enforces where packages live and which of them may import each other.
var Analyzer = &analysis.Analyzer{
	Name: "layout",
	Doc:  "enforces the cmd/, types/, edge and pkgs/ layout and the allowed imports between layers",
	Run:  run,
}

var edges string
