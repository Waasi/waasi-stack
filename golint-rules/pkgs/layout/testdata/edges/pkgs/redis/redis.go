package redis

import (
	_ "example.com/sample/pkgs/postgres" // want `Take it as an interface from types/\. Only cmd/ wires concrete types\.`
	_ "example.com/sample/triggers"      // want `Implementations must not depend on edge packages\. Move shared code to pkgs/models or pkgs/utils\.`
)
