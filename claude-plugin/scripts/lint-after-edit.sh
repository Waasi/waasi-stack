#!/bin/sh

has_lint_target() {
	[ -f "$1/Makefile" ] &&
		grep -Eq '^([^:#=[:space:]][^:#=]*[[:space:]])?lint([[:space:]][^:#=]*)?:([^=]|$)' "$1/Makefile"
}

worktree_root=$(git rev-parse --show-toplevel 2>/dev/null)

for root in "$worktree_root" "$CLAUDE_PROJECT_DIR"; do
	if [ -n "$root" ] && has_lint_target "$root"; then
		output=$(make --no-print-directory -C "$root" lint 2>&1) && exit 0
		printf 'make lint failed. Fix the root cause of these errors before continuing:\n%s\n' "$output" >&2
		exit 2
	fi
done

exit 0
