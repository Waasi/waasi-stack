package main

import (
	"golang.org/x/tools/go/analysis/multichecker"

	"github.com/waasi/wastack/golint-rules/pkgs/deps"
	"github.com/waasi/wastack/golint-rules/pkgs/layout"
)

func main() {
	layout.SetEdges("inputs", "triggers")
	deps.SetAllow("Config")
	multichecker.Main(deps.Analyzer, layout.Analyzer)
}
