# Decisions name their enforcement

**Context:** a decision that's only written down gets forgotten, and a fixed set of architecture rules doesn't fit every project.

**Options:** records only; a custom analyzer for each decision; settings in the project's linter first.

**Choice:** every record has an **Enforcement** line. If a check can catch code that breaks the decision, it's added in the same change: a setting in an existing linter first, and a custom rule only if no setting can express it and the user agrees. Otherwise the line says `review`, and the pre-push review checks the code against the record.

**Why:** settings such as `depguard` are short, already installed and easy to remove when a decision changes.

**Revisit if:** agents often write linter settings that don't catch what the decision forbids.

**Enforcement:** `review`, with the `unenforced-decision` category in the quality bar.
