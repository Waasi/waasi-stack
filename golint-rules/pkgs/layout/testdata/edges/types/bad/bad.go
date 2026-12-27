package bad

import (
	_ "example.com/sample/pkgs/postgres" // want `types/ may only depend on pkgs/models\.`
	_ "example.com/sample/pkgs/utils"    // want `types/ may only depend on pkgs/models\.`
	_ "example.com/sample/triggers"      // want `types/ may only depend on pkgs/models\.`
)
