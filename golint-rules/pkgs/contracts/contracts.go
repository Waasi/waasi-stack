package contracts

import (
	"go/ast"
	"go/types"

	"golang.org/x/tools/go/analysis"

	"github.com/waasi/waasi-stack/golint-rules/pkgs/utils"
)

func run(pass *analysis.Pass) (any, error) {
	modulePath, err := utils.ModulePath(pass)
	if err != nil {
		return nil, err
	}
	if !isInTypes(modulePath, utils.PackagePath(pass)) {
		return nil, nil
	}
	for _, file := range pass.Files {
		if !utils.IsTestFile(pass, file) && !ast.IsGenerated(file) {
			checkFunctions(pass, file)
			checkInterfaces(pass, modulePath, file)
		}
	}
	return nil, nil
}

func isInTypes(modulePath, packagePath string) bool {
	path, inModule := utils.RelativePath(modulePath, packagePath)
	return inModule && utils.IsUnder(path, "types")
}

func checkFunctions(pass *analysis.Pass, file *ast.File) {
	for _, decl := range file.Decls {
		if function, ok := decl.(*ast.FuncDecl); ok {
			pass.ReportRangef(function.Name, "%s", functionMessage)
		}
	}
}

func checkInterfaces(pass *analysis.Pass, modulePath string, file *ast.File) {
	ast.Inspect(file, func(node ast.Node) bool {
		if contract, ok := node.(*ast.InterfaceType); ok {
			checkMethods(pass, modulePath, contract)
		}
		return true
	})
}

func checkMethods(pass *analysis.Pass, modulePath string, contract *ast.InterfaceType) {
	for _, member := range contract.Methods.List {
		signature, ok := member.Type.(*ast.FuncType)
		if !ok {
			continue
		}
		ast.Inspect(signature, func(node ast.Node) bool {
			name, ok := node.(*ast.Ident)
			if !ok {
				return true
			}
			if used, ok := pass.TypesInfo.Uses[name].(*types.TypeName); ok && isMisplacedEntity(modulePath, used) {
				pass.ReportRangef(name, entityMessage, used.Name())
			}
			return true
		})
	}
}

func isMisplacedEntity(modulePath string, used *types.TypeName) bool {
	if used.Pkg() == nil || !isInTypes(modulePath, used.Pkg().Path()) {
		return false
	}
	named, ok := types.Unalias(used.Type()).(*types.Named)
	if !ok || !isInTypes(modulePath, packagePathOf(named)) {
		return false
	}
	switch named.Underlying().(type) {
	case *types.Interface, *types.Signature:
		return false
	}
	return true
}

func packagePathOf(named *types.Named) string {
	if named.Obj().Pkg() == nil {
		return ""
	}
	return named.Obj().Pkg().Path()
}
