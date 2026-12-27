package deps

import (
	"go/types"
	"strings"

	"golang.org/x/tools/go/analysis"

	"github.com/waasi/waasi-stack/golint-rules/pkgs/utils"
)

func init() {
	Analyzer.Flags.StringVar(&allow, "allow", "", "comma-separated type names allowed as non-interface Deps fields, such as Config")
}

// SetAllow presets the type names allowed as non-interface Deps fields. Call it
// before running the analyzer. The allow flag, when passed, replaces the preset.
func SetAllow(typeNames ...string) {
	allow = strings.Join(typeNames, ",")
}

func run(pass *analysis.Pass) (any, error) {
	modulePath, err := utils.ModulePath(pass)
	if err != nil {
		return nil, err
	}
	path, inModule := utils.RelativePath(modulePath, pass.Pkg.Path())
	if !inModule || path != "types" {
		return nil, nil
	}
	depsStruct, ok := findDeps(pass.Pkg)
	if !ok {
		return nil, nil
	}
	allowed := utils.ParseSet(allow)
	for field := range depsStruct.Fields() {
		if !types.IsInterface(field.Type()) && !allowed[typeName(field.Type())] {
			pass.Reportf(field.Pos(), "%s", message)
		}
	}
	return nil, nil
}

func findDeps(pkg *types.Package) (*types.Struct, bool) {
	name, ok := pkg.Scope().Lookup("Deps").(*types.TypeName)
	if !ok {
		return nil, false
	}
	depsStruct, ok := name.Type().Underlying().(*types.Struct)
	return depsStruct, ok
}

func typeName(fieldType types.Type) string {
	if pointer, ok := fieldType.(*types.Pointer); ok {
		fieldType = pointer.Elem()
	}
	switch fieldType := fieldType.(type) {
	case *types.Alias:
		return fieldType.Obj().Name()
	case *types.Named:
		return fieldType.Obj().Name()
	case *types.Basic:
		return fieldType.Name()
	}
	return ""
}
