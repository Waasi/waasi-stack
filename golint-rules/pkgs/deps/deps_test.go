package deps_test

import (
	"path/filepath"
	"testing"

	"golang.org/x/tools/go/analysis/analysistest"

	"github.com/waasi/waasi-stack/golint-rules/pkgs/deps"
)

func TestDefaultAllowsOnlyInterfaces(t *testing.T) {
	analysistest.Run(t, filepath.Join(analysistest.TestData(), "default"), deps.Analyzer, "./...")
}

func TestAllowFlag(t *testing.T) {
	setAllow(t, "Config")
	analysistest.Run(t, filepath.Join(analysistest.TestData(), "allow"), deps.Analyzer, "./...")
}

func TestMissingDepsStruct(t *testing.T) {
	analysistest.Run(t, filepath.Join(analysistest.TestData(), "missing"), deps.Analyzer, "./...")
}

func setAllow(t *testing.T, value string) {
	t.Helper()
	if err := deps.Analyzer.Flags.Set("allow", value); err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() {
		if err := deps.Analyzer.Flags.Set("allow", ""); err != nil {
			t.Error(err)
		}
	})
}
