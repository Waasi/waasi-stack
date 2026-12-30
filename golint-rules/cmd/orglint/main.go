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
