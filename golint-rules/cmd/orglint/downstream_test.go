package main

import (
	"errors"
	"os"
	"os/exec"
	"path/filepath"
	"slices"
	"strings"
	"testing"
)

func TestDownstreamPresets(t *testing.T) {
	linter := buildDownstream(t)
	broken := []string{
		"inputs.go:3:8: Depend on the interface in types/ and receive it through Deps.",
		"loose.go:1:9: Code goes under pkgs/. Only cmd/, types/ and the project's edge folders go at the module root.",
		"types.go:9:2: Deps fields must be interfaces. Define an interface in types/ and have the implementation satisfy it.",
	}
	tests := []struct {
		name    string
		module  string
		command []string
		want    []string
	}{
		{"clean", "clean", []string{linter, "./..."}, nil},
		{"clean with go vet", "clean", []string{"go", "vet", "-vettool=" + linter, "./..."}, nil},
		{"broken", "broken", []string{linter, "./..."}, broken},
		{"broken with go vet", "broken", []string{"go", "vet", "-vettool=" + linter, "./..."}, broken},
		{"flags replace presets", "clean", []string{linter, "-layout.edges=triggers", "-deps.allow=", "./..."}, []string{
			"inputs.go:1:9: Code goes under pkgs/. Only cmd/, types/ and the project's edge folders go at the module root.",
			"types.go:6:2: Deps fields must be interfaces. Define an interface in types/ and have the implementation satisfy it.",
		}},
	}
	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			got := diagnostics(t, filepath.Join("testdata", test.module), test.command)
			if !slices.Equal(got, test.want) {
				t.Errorf("got:\n%s\nwant:\n%s", strings.Join(got, "\n"), strings.Join(test.want, "\n"))
			}
		})
	}
}

func buildDownstream(t *testing.T) string {
	t.Helper()
	linter := filepath.Join(t.TempDir(), "downstream")
	if output, err := exec.Command("go", "build", "-o", linter, "./testdata/downstream").CombinedOutput(); err != nil {
		t.Fatalf("build downstream linter: %v\n%s", err, output)
	}
	return linter
}

func diagnostics(t *testing.T, module string, command []string) []string {
	t.Helper()
	cmd := exec.Command(command[0], command[1:]...)
	cmd.Dir = module
	cmd.Env = append(os.Environ(), "GOWORK=off")
	output, err := cmd.CombinedOutput()
	var exit *exec.ExitError
	if err != nil && !errors.As(err, &exit) {
		t.Fatal(err)
	}
	var found []string
	for line := range strings.Lines(string(output)) {
		if !strings.HasPrefix(line, "#") {
			file, rest, _ := strings.Cut(strings.TrimSpace(line), ":")
			found = append(found, filepath.Base(file)+":"+rest)
		}
	}
	if (err != nil) != (len(found) > 0) {
		t.Errorf("exit error %v does not match %d diagnostics", err, len(found))
	}
	slices.Sort(found)
	return found
}
