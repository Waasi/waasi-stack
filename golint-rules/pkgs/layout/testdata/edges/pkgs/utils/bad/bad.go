package bad

import (
	_ "example.com/sample/pkgs/postgres" // want `This package must not depend on the rest of the app\.`
	_ "example.com/sample/pkgs/types"    // want `This package must not depend on the rest of the app\.`
	_ "example.com/sample/pkgs/utils"
)
