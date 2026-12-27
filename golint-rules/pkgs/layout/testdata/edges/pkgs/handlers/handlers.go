package handlers

import (
	_ "example.com/sample/pkgs/postgres" // want `Depend on the interface in pkgs/types and receive it through Deps\.`
	_ "example.com/sample/pkgs/routers"
	_ "example.com/sample/pkgs/types"
	_ "example.com/sample/pkgs/utils"
)
