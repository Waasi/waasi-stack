package v1

import (
	_ "example.com/sample/handlers"
	_ "example.com/sample/pkgs/postgres/queries" // want `Depend on the interface in types/ and receive it through Deps\.`
)
