package fileroles

import "golang.org/x/tools/go/analysis"

// Analyzer enforces which file each kind of declaration lives in.
var Analyzer = &analysis.Analyzer{
	Name: "fileroles",
	Doc:  "enforces that types, constants, errors, vars and constructors outside cmd/ live in their own files",
	Run:  run,
}
