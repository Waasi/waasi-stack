package contracts_test

import (
	"testing"

	"golang.org/x/tools/go/analysis/analysistest"

	"github.com/waasi/waasi-stack/golint-rules/pkgs/contracts"
)

func TestAnalyzer(t *testing.T) {
	analysistest.Run(t, analysistest.TestData(), contracts.Analyzer, "./...")
}
