#!/bin/sh

has_lint_target() {
	[ -f "$1/Makefile" ] &&
		grep -Eq '^([^:#=[:space:]][^:#=]*[[:space:]])?lint([[:space:]][^:#=]*)?:([^=]|$)' "$1/Makefile"
}

repo_of() {
	git -C "$1" rev-parse --show-toplevel 2>/dev/null
}

lint() {
	[ -n "$1" ] && has_lint_target "$1" || return 0
	output=$(make --no-print-directory -C "$1" lint 2>&1) && exit 0
	printf 'make lint failed in %s. Fix the root cause of these errors before continuing:\n%s\n' "$1" "$output" >&2
	exit 2
}

edited_file=$(jq -r '.tool_input.file_path // empty' 2>/dev/null)

if [ -n "$edited_file" ]; then
	lint "$(repo_of "$(dirname "$edited_file")")"
else
	lint "$(repo_of .)"
	lint "$CLAUDE_PROJECT_DIR"
fi
exit 0
