//go:build go1.18

// detached from the package clause // want "comment not allowed"

// Package a is documented.
package a

// Imports are documented.
import (
	// reason for fmt // want "comment not allowed"
	"fmt"
)

// Documented has a doc comment
// on two lines.
func Documented() {
	// first line // want "comment not allowed"
	// second line // want "comment not allowed"
	fmt.Println("// inside a string")
	fmt.Println("x") // trailing // want "comment not allowed"
	/* block // want "comment not allowed" */
}

// Constants are documented.
const (
	// One is documented.
	One = 1
	Two = 2 // trailing // want "comment not allowed"
)

// T is documented.
type T struct {
	// Field is documented.
	Field int
	Other int // trailing // want "comment not allowed"
	// unexported field // want "comment not allowed"
	hidden int
}

type (
	// I is documented.
	I interface {
		// Method is documented.
		Method()
		// unexported method // want "comment not allowed"
		hidden()
	}
)

//go:noinline
func Directives() {
	fmt.Println() //nolint:errcheck
	fmt.Println() //nolint
	fmt.Println() //nolinting // want "comment not allowed"
	//linear scan // want "comment not allowed"
	//exported for tests // want "comment not allowed"
	//lint:ignore SA1000 reason // want "comment not allowed"
	fmt.Println()
}

//export Exported

func Notes() {
	// WHY: the upstream service rejects
	// empty batches.
	fmt.Println()
	fmt.Println() // WHY: trailing reason
	// WHY:missing space // want "comment not allowed"

	// why: lowercase // want "comment not allowed"

	// prose first // want "comment not allowed"
	// WHY: too late // want "comment not allowed"
	fmt.Println()

	type local struct {
		// Field is local // want "comment not allowed"
		Field int
	}
}

// section separator // want "comment not allowed"

func Last() {}
