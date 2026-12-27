package v1

import (
	_ "example.com/sample/pkgs/handlers"
	_ "example.com/sample/pkgs/postgres/queries" // want `Depend on the interface in pkgs/types and receive it through Deps\.`
)
