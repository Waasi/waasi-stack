package nocomment

import (
	"go/ast"
	"go/token"
	"regexp"
	"strings"

	"golang.org/x/tools/go/analysis"
)

const message = "comment not allowed: remove it and say it in code instead. " +
	"Rename the variable or function, extract a well-named function, or add a test. " +
	"If this is a workaround, fix the root cause"

var (
	directivePattern = regexp.MustCompile(`^//(go:[a-z]|nolint(:|\s|$)|line .*:\d+$|export [\pL_][\pL\d_]*$)`)
	whyPattern       = regexp.MustCompile(`^// WHY: \S`)
)

var Analyzer = &analysis.Analyzer{
	Name: "nocomment",
	Doc:  "bans comments except godoc, directives and WHY notes",
	Run:  run,
}

func run(pass *analysis.Pass) (any, error) {
	for _, file := range pass.Files {
		filename := pass.Fset.PositionFor(file.Package, false).Filename
		if strings.HasSuffix(filename, "_test.go") || ast.IsGenerated(file) {
			continue
		}
		checkFile(pass, file)
	}
	return nil, nil
}

func checkFile(pass *analysis.Pass, file *ast.File) {
	godoc := collectGodoc(file)
	for _, group := range file.Comments {
		if godoc[group] || whyPattern.MatchString(group.List[0].Text) {
			continue
		}
		for _, comment := range group.List {
			if directivePattern.MatchString(comment.Text) {
				continue
			}
			pass.Report(analysis.Diagnostic{
				Pos:     comment.Pos(),
				End:     comment.End(),
				Message: message,
			})
		}
	}
}

func collectGodoc(file *ast.File) map[*ast.CommentGroup]bool {
	godoc := map[*ast.CommentGroup]bool{file.Doc: true}
	for _, decl := range file.Decls {
		switch decl := decl.(type) {
		case *ast.FuncDecl:
			godoc[decl.Doc] = true
		case *ast.GenDecl:
			godoc[decl.Doc] = true
			if decl.Tok != token.IMPORT {
				addSpecDocs(godoc, decl.Specs)
			}
		}
	}
	return godoc
}

func addSpecDocs(godoc map[*ast.CommentGroup]bool, specs []ast.Spec) {
	for _, spec := range specs {
		switch spec := spec.(type) {
		case *ast.ValueSpec:
			godoc[spec.Doc] = true
		case *ast.TypeSpec:
			godoc[spec.Doc] = true
			addMemberDocs(godoc, spec.Type)
		}
	}
}

func addMemberDocs(godoc map[*ast.CommentGroup]bool, typeExpr ast.Expr) {
	var members *ast.FieldList
	switch typeExpr := typeExpr.(type) {
	case *ast.StructType:
		members = typeExpr.Fields
	case *ast.InterfaceType:
		members = typeExpr.Methods
	default:
		return
	}
	for _, member := range members.List {
		if hasExportedName(member) {
			godoc[member.Doc] = true
		}
	}
}

func hasExportedName(field *ast.Field) bool {
	for _, name := range field.Names {
		if name.IsExported() {
			return true
		}
	}
	return false
}
