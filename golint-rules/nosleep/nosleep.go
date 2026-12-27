package nosleep

import (
	"go/ast"
	"go/token"
	"go/types"

	"golang.org/x/tools/go/analysis"
	"golang.org/x/tools/go/types/typeutil"
)

const (
	guidance = "If you're waiting for something to happen, wait on it directly: " +
		"a channel, sync.WaitGroup, or context with a deadline. " +
		"If you need a delay between retries, use a ticker or timer with ctx. " +
		"In tests, poll with a deadline instead of sleeping"
	sleepMessage = "don't use time.Sleep. " + guidance
	afterMessage = "don't use a bare <-time.After as a sleep. " + guidance
)

var Analyzer = &analysis.Analyzer{
	Name: "nosleep",
	Doc:  "bans time.Sleep and bare <-time.After; timing problems need synchronization, not waiting",
	Run:  run,
}

func run(pass *analysis.Pass) (any, error) {
	for _, file := range pass.Files {
		if ast.IsGenerated(file) {
			continue
		}
		checkFile(pass, file)
	}
	return nil, nil
}

func checkFile(pass *analysis.Pass, file *ast.File) {
	selectCases := map[ast.Stmt]bool{}
	ast.Inspect(file, func(node ast.Node) bool {
		switch node := node.(type) {
		case *ast.CommClause:
			selectCases[node.Comm] = true
		case *ast.ExprStmt:
			if !selectCases[node] && isAfterReceive(pass.TypesInfo, node.X) {
				pass.ReportRangef(node, "%s", afterMessage)
			}
		case *ast.Ident:
			if isFunc(pass.TypesInfo.Uses[node], "time.Sleep") {
				pass.ReportRangef(node, "%s", sleepMessage)
			}
		}
		return true
	})
}

func isAfterReceive(info *types.Info, expr ast.Expr) bool {
	receive, ok := ast.Unparen(expr).(*ast.UnaryExpr)
	if !ok || receive.Op != token.ARROW {
		return false
	}
	call, ok := ast.Unparen(receive.X).(*ast.CallExpr)
	return ok && isFunc(typeutil.Callee(info, call), "time.After")
}

func isFunc(object types.Object, fullName string) bool {
	fn, ok := object.(*types.Func)
	return ok && fn.FullName() == fullName
}
