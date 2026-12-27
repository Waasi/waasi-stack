package events

import (
	_ "example.com/sample/pkgs/types"
	_ "example.com/sample/pkgs/utils" // want `This package must not depend on the rest of the app\.`
)
