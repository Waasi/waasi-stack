package layout

import (
	"go/ast"
	"strconv"
	"strings"

	"golang.org/x/tools/go/analysis"

	"github.com/waasi/waasi-stack/golint-rules/pkgs/utils"
)

func init() {
	Analyzer.Flags.StringVar(&edges, "edges", "", "comma-separated names of the folders at the module root where outside input enters")
}

// SetEdges presets the edge folders at the module root. Call it before running
// the analyzer. The edges flag, when passed, replaces the preset.
func SetEdges(folders ...string) {
	edges = strings.Join(folders, ",")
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
	checkImports(pass, modulePath, path)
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
	default:
		return folderMisplacement(path, utils.ParseSet(edges))
	}
	return ""
}

func folderMisplacement(path string, edgeFolders map[string]bool) string {
	inPkgs, isUnderPkgs := strings.CutPrefix(path, "pkgs/")
	folder := firstFolder(inPkgs)
	switch {
	case isUnderPkgs && folder == "types":
		return typesAtRootMessage
	case isUnderPkgs && edgeFolders[folder]:
		return edgesAtRootMessage
	case isUnderPkgs, folder == "types", edgeFolders[folder]:
		return ""
	case folder == "models":
		return modelsInPkgsMessage
	case folder == "utils":
		return utilsInPkgsMessage
	}
	return codeMessage
}

func firstFolder(path string) string {
	folder, _, _ := strings.Cut(path, "/")
	return folder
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
	importer, ok := locate(path, edgeFolders)
	if !ok {
		return
	}
	for _, file := range pass.Files {
		for _, spec := range file.Imports {
			importedPath, ok := pathInModule(modulePath, spec)
			if !ok {
				continue
			}
			imported, ok := locate(importedPath, edgeFolders)
			if !ok || imported == importer {
				continue
			}
			if message := importAdvice(importer.layer, imported.layer); message != "" {
				pass.ReportRangef(spec, "%s", message)
			}
		}
	}
}

func pathInModule(modulePath string, spec *ast.ImportSpec) (string, bool) {
	importPath, err := strconv.Unquote(spec.Path.Value)
	if err != nil {
		return "", false
	}
	return utils.RelativePath(modulePath, importPath)
}

func locate(path string, edgeFolders map[string]bool) (location, bool) {
	inPkgs, isUnderPkgs := strings.CutPrefix(path, "pkgs/")
	folder := firstFolder(inPkgs)
	switch {
	case isUnderPkgs && folder == "models":
		return location{modelsLayer, folder}, true
	case isUnderPkgs && folder == "utils":
		return location{utilsLayer, folder}, true
	case isUnderPkgs:
		return location{implementationLayer, folder}, true
	case folder == "types":
		return location{typesLayer, folder}, true
	case edgeFolders[folder]:
		return location{edgeLayer, folder}, true
	}
	return location{}, false
}

func importAdvice(importer, imported layer) string {
	switch {
	case importer == utilsLayer:
		return utilsMessage
	case importer == modelsLayer && imported != utilsLayer:
		return modelsMessage
	case importer == typesLayer && imported != modelsLayer:
		return typesMessage
	case importer == edgeLayer && imported == implementationLayer:
		return edgeToImplementationMessage
	case importer == implementationLayer && imported == implementationLayer:
		return implementationToImplementationMessage
	case importer == implementationLayer && imported == edgeLayer:
		return implementationToEdgeMessage
	}
	return ""
}
