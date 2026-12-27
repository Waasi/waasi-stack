package handlers

import (
	_ "example.com/sample/pkgs/postgres" // want `Take it as an interface from pkgs/types\. Only cmd/ wires concrete types\.`
	_ "example.com/sample/pkgs/types"
)
