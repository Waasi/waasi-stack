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
	multichecker.Main(
		contracts.Analyzer,
		deps.Analyzer,
		fileroles.Analyzer,
		layout.Analyzer,
		nocomment.Analyzer,
		nosleep.Analyzer,
	)
}
