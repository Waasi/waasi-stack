package widgets

import (
	"errors"
	problems "errors"
	"fmt"
)

type local struct{} // want `Move this type to types\.go\.`

type localAlias = Widget // want `Move this type to types\.go\.`

type generic[T any] struct{} // want `Move this type to types\.go\.`

const limit = 1 // want `Move this const to constants\.go\.`

var _ fmt.Stringer = Widget{}

var _, count = 1, 2 // want `Move this var to vars\.go\.`

var ErrLocal = errors.New("local") // want `Move this var to errors\.go\.`

var errRenamed = problems.New("renamed") // want `Move this var to errors\.go\.`

var errFormatted = fmt.Errorf("formatted") // want `Move this var to errors\.go\.`

var errTyped error // want `Move this var to vars\.go\.`

var ErrPair, number = errors.New("pair"), 1 // want `Move this var to vars\.go\.`

func init() {
	type inside struct{}
	const inner = 1
	var _ = inside{}
}

func NewWidget() Widget { return Widget{} } // want `Move this function to new\.go\.`

func newWidget() Widget { return Widget{} }

func helper() {}

func (Widget) NewChild() Widget { return Widget{} }

func (Widget) String() string { return "" }
