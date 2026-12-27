package inputs

import (
	_ "example.com/sample/pkgs/models"
	_ "example.com/sample/pkgs/postgres" // want `Depend on the interface in types/ and receive it through Deps\.`
	_ "example.com/sample/pkgs/utils"
	_ "example.com/sample/triggers"
	_ "example.com/sample/types"
)
