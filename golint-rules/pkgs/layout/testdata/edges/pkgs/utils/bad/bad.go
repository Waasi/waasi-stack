package bad

import (
	_ "example.com/sample/pkgs/models"   // want `pkgs/utils must not depend on the rest of the app\.`
	_ "example.com/sample/pkgs/postgres" // want `pkgs/utils must not depend on the rest of the app\.`
	_ "example.com/sample/pkgs/utils"
	_ "example.com/sample/types"         // want `pkgs/utils must not depend on the rest of the app\.`
)
