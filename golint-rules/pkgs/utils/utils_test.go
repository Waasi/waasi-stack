package utils_test

import (
	"errors"
	"maps"
	"testing"

	"golang.org/x/tools/go/analysis"

	"github.com/waasi/waasi-stack/golint-rules/pkgs/utils"
)

func TestModulePath(t *testing.T) {
	for name, module := range map[string]*analysis.Module{"nil": nil, "empty": {}} {
		if _, err := utils.ModulePath(&analysis.Pass{Module: module}); !errors.Is(err, utils.ErrNoModule) {
			t.Errorf("%s module: got %v, want ErrNoModule", name, err)
		}
	}
	got, err := utils.ModulePath(&analysis.Pass{Module: &analysis.Module{Path: "example.com/sample"}})
	if err != nil || got != "example.com/sample" {
		t.Errorf("got %q, %v", got, err)
	}
}

func TestRelativePath(t *testing.T) {
	tests := []struct {
		packagePath string
		want        string
		inModule    bool
	}{
		{"example.com/sample", "", true},
		{"example.com/sample/pkgs/types", "pkgs/types", true},
		{"example.com/sample2/pkgs/types", "", false},
		{"fmt", "", false},
	}
	for _, test := range tests {
		got, ok := utils.RelativePath("example.com/sample", test.packagePath)
		if ok != test.inModule || (ok && got != test.want) {
			t.Errorf("%s: got %q, %v", test.packagePath, got, ok)
		}
	}
}

func TestParseSet(t *testing.T) {
	if got := utils.ParseSet(""); len(got) != 0 {
		t.Errorf("empty list: got %v", got)
	}
	want := map[string]bool{"handlers": true, "routers": true}
	if got := utils.ParseSet("handlers, routers,"); !maps.Equal(got, want) {
		t.Errorf("got %v, want %v", got, want)
	}
}
