package widgets

import (
	"errors"
	"fmt"
)

var ErrPlain = errors.New("plain")

var (
	ErrWrapped = fmt.Errorf("wrapped: %w", ErrPlain)
	retries    = 3 // want `Move this var to vars\.go\.`
)
