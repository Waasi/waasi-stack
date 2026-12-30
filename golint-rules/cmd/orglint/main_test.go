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

func TestOnlyChecksHowCodeIsWritten(t *testing.T) {
	linter := buildLinter(t)
	broken := []string{"loose.go:6:2: ", "loose.go:7:7: "}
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
	}
	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			got := diagnostics(t, filepath.Join("testdata", test.module), test.command)
			if !slices.EqualFunc(got, test.want, strings.HasPrefix) {
				t.Errorf("got:\n%s\nwant prefixes:\n%s", strings.Join(got, "\n"), strings.Join(test.want, "\n"))
			}
		})
	}
}

func TestRejectsArchitectureFlags(t *testing.T) {
	linter := buildLinter(t)
	for _, flag := range []string{"-layout=false", "-layout.edges=", "-contracts", "-deps=false", "-deps.allow=Config", "-fileroles=false"} {
		cmd := exec.Command(linter, flag, "./...")
		cmd.Dir = filepath.Join("testdata", "clean")
		output, err := cmd.CombinedOutput()
		if err == nil || !strings.Contains(string(output), "flag provided but not defined") {
			t.Errorf("%s: got %v, %s", flag, err, output)
		}
	}
}

func buildLinter(t *testing.T) string {
	t.Helper()
	linter := filepath.Join(t.TempDir(), "orglint")
	if output, err := exec.Command("go", "build", "-o", linter, ".").CombinedOutput(); err != nil {
		t.Fatalf("build orglint: %v\n%s", err, output)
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
