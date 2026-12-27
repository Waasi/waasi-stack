package nosleep_test

import (
	"testing"

	"golang.org/x/tools/go/analysis/analysistest"

	"github.com/waasi/waasi-stack/golint-rules/nosleep"
)

func TestAnalyzer(t *testing.T) {
	analysistest.Run(t, analysistest.TestData(), nosleep.Analyzer, "a")
}
