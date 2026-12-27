package postgres_test

import (
	_ "example.com/sample/pkgs/postgres"
	_ "example.com/sample/pkgs/redis" // want `Take it as an interface from types/\. Only cmd/ wires concrete types\.`
)
