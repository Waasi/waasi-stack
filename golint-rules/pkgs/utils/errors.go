package utils

import "errors"

// ErrNoModule reports that the driver supplied no module path.
var ErrNoModule = errors.New("module path unavailable: run the linter inside a Go module on packages, such as ./..., not on individual files")
