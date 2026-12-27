package layout_test

import (
	"path/filepath"
	"testing"

	"golang.org/x/tools/go/analysis/analysistest"

	"github.com/waasi/waasi-stack/golint-rules/pkgs/layout"
)

func TestWithEdges(t *testing.T) {
	setEdges(t, "handlers, middleware,routers")
	analysistest.Run(t, filepath.Join(analysistest.TestData(), "edges"), layout.Analyzer, "./...")
}

func TestDefaultHasNoEdges(t *testing.T) {
	analysistest.Run(t, filepath.Join(analysistest.TestData(), "noedges"), layout.Analyzer, "./...")
}

func setEdges(t *testing.T, value string) {
	t.Helper()
	if err := layout.Analyzer.Flags.Set("edges", value); err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() {
		if err := layout.Analyzer.Flags.Set("edges", ""); err != nil {
			t.Error(err)
		}
	})
}
