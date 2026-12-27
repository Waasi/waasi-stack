package redis

import (
	_ "example.com/sample/pkgs/postgres" // want `Take it as an interface from pkgs/types\. Only cmd/ wires concrete types\.`
	_ "example.com/sample/pkgs/routers"  // want `Implementations must not depend on edge packages\. Move shared code to pkgs/types or pkgs/utils\.`
)
