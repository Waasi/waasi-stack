package utils

import (
	"go/ast"
	"strings"

	"golang.org/x/tools/go/analysis"
)

// ModulePath returns the path of the module that contains the analyzed package.
func ModulePath(pass *analysis.Pass) (string, error) {
	if pass.Module == nil || pass.Module.Path == "" {
		return "", ErrNoModule
	}
	return pass.Module.Path, nil
}

// PackagePath returns the analyzed package's import path. An external test
// package gets the path of the package it tests.
func PackagePath(pass *analysis.Pass) string {
	if IsExternalTest(pass) {
		return strings.TrimSuffix(pass.Pkg.Path(), "_test")
	}
	return pass.Pkg.Path()
}

// RelativePath returns packagePath relative to modulePath, and whether the
// package belongs to the module. The module's root package is "".
func RelativePath(modulePath, packagePath string) (string, bool) {
	if packagePath == modulePath {
		return "", true
	}
	return strings.CutPrefix(packagePath, modulePath+"/")
}

// IsUnder reports whether path is folder or lies inside it.
func IsUnder(path, folder string) bool {
	return path == folder || strings.HasPrefix(path, folder+"/")
}

// IsExternalTest reports whether the analyzed package is a foo_test package.
func IsExternalTest(pass *analysis.Pass) bool {
	return strings.HasSuffix(pass.Pkg.Name(), "_test") && strings.HasSuffix(pass.Pkg.Path(), "_test")
}

// IsTestMain reports whether the analyzed package is the main package that
// go test generates.
func IsTestMain(pass *analysis.Pass) bool {
	return pass.Pkg.Name() == "main" && strings.HasSuffix(pass.Pkg.Path(), ".test")
}

// Filename returns the name of the file on disk, ignoring line directives.
func Filename(pass *analysis.Pass, file *ast.File) string {
	return pass.Fset.PositionFor(file.Package, false).Filename
}

// IsTestFile reports whether the file's name ends in _test.go.
func IsTestFile(pass *analysis.Pass, file *ast.File) bool {
	return strings.HasSuffix(Filename(pass, file), "_test.go")
}
