package layout

import (
	"go/ast"
	"strconv"
	"strings"

	"golang.org/x/tools/go/analysis"

	"github.com/waasi/waasi-stack/golint-rules/pkgs/utils"
)

func init() {
	Analyzer.Flags.StringVar(&edges, "edges", "", "comma-separated edge folder names under pkgs/, such as handlers,middleware,routers")
}

func run(pass *analysis.Pass) (any, error) {
	modulePath, err := utils.ModulePath(pass)
	if err != nil {
		return nil, err
	}
	path, inModule := utils.RelativePath(modulePath, utils.PackagePath(pass))
	if !inModule || utils.IsTestMain(pass) {
		return nil, nil
	}
	if message := misplacement(pass, path); message != "" {
		reportPackage(pass, message)
		return nil, nil
	}
	if utils.IsUnder(path, "pkgs") {
		checkImports(pass, modulePath, path)
	}
	return nil, nil
}

func misplacement(pass *analysis.Pass, path string) string {
	switch {
	case utils.IsExternalTest(pass):
		return ""
	case pass.Pkg.Name() == "main":
		if !strings.HasPrefix(path, "cmd/") {
			return mainMessage
		}
	case !utils.IsUnder(path, "pkgs"):
		return codeMessage
	}
	return ""
}

func reportPackage(pass *analysis.Pass, message string) {
	for _, file := range pass.Files {
		if !utils.IsTestFile(pass, file) {
			pass.ReportRangef(file.Name, "%s", message)
			return
		}
	}
}

func checkImports(pass *analysis.Pass, modulePath, path string) {
	edgeFolders := utils.ParseSet(edges)
	importer := locate(path, edgeFolders)
	for _, file := range pass.Files {
		for _, spec := range file.Imports {
			importedPath, ok := pathUnderPkgs(modulePath, spec)
			if !ok {
				continue
			}
			if message := importAdvice(importer, locate(importedPath, edgeFolders)); message != "" {
				pass.ReportRangef(spec, "%s", message)
			}
		}
	}
}

func pathUnderPkgs(modulePath string, spec *ast.ImportSpec) (string, bool) {
	importPath, err := strconv.Unquote(spec.Path.Value)
	if err != nil {
		return "", false
	}
	path, inModule := utils.RelativePath(modulePath, importPath)
	return path, inModule && utils.IsUnder(path, "pkgs")
}

func locate(path string, edgeFolders map[string]bool) location {
	folder, _, _ := strings.Cut(strings.TrimPrefix(path, "pkgs/"), "/")
	switch {
	case folder == "types":
		return location{typesLayer, folder}
	case folder == "utils":
		return location{utilsLayer, folder}
	case edgeFolders[folder]:
		return location{edgeLayer, folder}
	default:
		return location{implementationLayer, folder}
	}
}

func importAdvice(importer, imported location) string {
	if importer.folder == imported.folder {
		return ""
	}
	if importer.layer == typesLayer || importer.layer == utilsLayer {
		return foundationMessage
	}
	switch {
	case importer.layer == edgeLayer && imported.layer == implementationLayer:
		return edgeToImplementationMessage
	case importer.layer == implementationLayer && imported.layer == implementationLayer:
		return implementationToImplementationMessage
	case importer.layer == implementationLayer && imported.layer == edgeLayer:
		return implementationToEdgeMessage
	}
	return ""
}
