package widgets

import "errors"

var Default = Widget{}

var ErrMisplaced = errors.New("misplaced") // want `Move this var to errors\.go\.`
