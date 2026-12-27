package nocomment

import (
	"regexp"

	"golang.org/x/tools/go/analysis"
)

var (
	directivePattern = regexp.MustCompile(`^//(go:[a-z]|nolint(:|\s|$)|line .*:\d+$|export [\pL_][\pL\d_]*$)`)
	whyPattern       = regexp.MustCompile(`^// WHY: \S`)
)

var Analyzer = &analysis.Analyzer{
	Name: "nocomment",
	Doc:  "bans comments except godoc, directives and WHY notes",
	Run:  run,
}
