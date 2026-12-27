package nosleep

import "golang.org/x/tools/go/analysis"

var Analyzer = &analysis.Analyzer{
	Name: "nosleep",
	Doc:  "bans time.Sleep and bare <-time.After; timing problems need synchronization, not waiting",
	Run:  run,
}
