package main

import (
	"golang.org/x/tools/go/analysis/multichecker"

	"github.com/waasi/waasi-stack/golint-rules/nocomment"
	"github.com/waasi/waasi-stack/golint-rules/nosleep"
)

func main() {
	multichecker.Main(
		nocomment.Analyzer,
		nosleep.Analyzer,
	)
}
