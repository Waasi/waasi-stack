package fileroles_test

import (
	"testing"

	"golang.org/x/tools/go/analysis/analysistest"

	"github.com/waasi/waasi-stack/golint-rules/pkgs/fileroles"
)

func TestAnalyzer(t *testing.T) {
	analysistest.Run(t, analysistest.TestData(), fileroles.Analyzer, "./...")
}
