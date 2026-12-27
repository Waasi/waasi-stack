package fileroles

import (
	"go/ast"
	"go/token"
	"go/types"
	"path/filepath"
	"strings"

	"golang.org/x/tools/go/analysis"
	"golang.org/x/tools/go/types/typeutil"

	"github.com/waasi/waasi-stack/golint-rules/pkgs/utils"
)

func run(pass *analysis.Pass) (any, error) {
	modulePath, err := utils.ModulePath(pass)
	if err != nil {
		return nil, err
	}
	path, inModule := utils.RelativePath(modulePath, utils.PackagePath(pass))
	if !inModule || !utils.IsUnder(path, "pkgs") {
		return nil, nil
	}
	for _, file := range pass.Files {
		if !utils.IsTestFile(pass, file) && !ast.IsGenerated(file) {
			checkFile(pass, file)
		}
	}
	return nil, nil
}

func checkFile(pass *analysis.Pass, file *ast.File) {
	filename := filepath.Base(utils.Filename(pass, file))
	for _, decl := range file.Decls {
		switch decl := decl.(type) {
		case *ast.FuncDecl:
			if decl.Recv == nil && strings.HasPrefix(decl.Name.Name, "New") {
				requireFile(pass, decl.Name, filename, "function", newFile)
			}
		case *ast.GenDecl:
			checkGenDecl(pass, decl, filename)
		}
	}
}

func checkGenDecl(pass *analysis.Pass, decl *ast.GenDecl, filename string) {
	switch decl.Tok {
	case token.TYPE:
		requireFile(pass, decl, filename, "type", typesFile)
	case token.CONST:
		requireFile(pass, decl, filename, "const", constantsFile)
	case token.VAR:
		for _, spec := range decl.Specs {
			checkVar(pass, spec.(*ast.ValueSpec), filename)
		}
	}
}

func checkVar(pass *analysis.Pass, spec *ast.ValueSpec, filename string) {
	switch {
	case isBlank(spec):
		return
	case isError(pass.TypesInfo, spec):
		requireFile(pass, spec, filename, "var", errorsFile)
	default:
		requireFile(pass, spec, filename, "var", varsFile)
	}
}

func requireFile(pass *analysis.Pass, node ast.Node, filename, kind, want string) {
	if filename != want {
		pass.ReportRangef(node, "Move this %s to %s.", kind, want)
	}
}

func isBlank(spec *ast.ValueSpec) bool {
	for _, name := range spec.Names {
		if name.Name != "_" {
			return false
		}
	}
	return true
}

func isError(info *types.Info, spec *ast.ValueSpec) bool {
	for _, value := range spec.Values {
		if !isErrorConstructor(info, value) {
			return false
		}
	}
	return len(spec.Values) > 0
}

func isErrorConstructor(info *types.Info, value ast.Expr) bool {
	call, ok := ast.Unparen(value).(*ast.CallExpr)
	if !ok {
		return false
	}
	fn, ok := typeutil.Callee(info, call).(*types.Func)
	return ok && (fn.FullName() == "errors.New" || fn.FullName() == "fmt.Errorf")
}
