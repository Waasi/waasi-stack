# orglint has no architecture rules

**Context:** `layout`, `contracts`, `deps` and `fileroles` enforced one Go project structure. It clashed with projects and frameworks that have their own: a new fibril project failed lint on code that fibril generates.

**Options:** keep the rules and add exceptions for each framework; make them optional; remove them.

**Choice:** remove them. `orglint` only checks how Go code is written. Each project decides its own structure and enforces it with its own linter settings. This covers the Go rules only: `/wastack:rn` still sets up import rules for its fixed Expo structure.

**Why:** wastack is about how agents work, not how a Go app is shaped, and the rules made `/wastack:go` ask questions most projects couldn't answer yet.

**Revisit if:** many Go projects end up writing the same `depguard` rules by hand.

**Enforcement:** `TestOnlyChecksHowCodeIsWritten` and `TestRejectsArchitectureFlags` in `golint-rules/cmd/orglint` keep the old rules and flags out. `review` for new rules.
