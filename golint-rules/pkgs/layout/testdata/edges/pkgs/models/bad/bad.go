package bad

import (
	_ "example.com/sample/inputs" // want `pkgs/models may only depend on pkgs/utils\.`
	_ "example.com/sample/pkgs/models"
	_ "example.com/sample/pkgs/postgres" // want `pkgs/models may only depend on pkgs/utils\.`
	_ "example.com/sample/types"         // want `pkgs/models may only depend on pkgs/utils\.`
)
