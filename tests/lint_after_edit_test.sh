#!/bin/sh
set -u

script=$(cd "$(dirname "$0")/.." && pwd)/claude-plugin/scripts/lint-after-edit.sh
root=$(cd "$(mktemp -d)" && pwd -P)
trap 'rm -rf "$root"' EXIT
failed=0

expect() {
	name=$1 want=$2 text=$3
	shift 3
	output=$("$@" 2>&1)
	got=$?
	if [ "$got" -eq "$want" ] && printf '%s\n' "$output" | grep -qF -- "$text"; then
		printf 'ok    %s\n' "$name"
	else
		printf 'FAIL  %s (exit %s, wanted %s with: %s)\n%s\n' "$name" "$got" "$want" "$text" "$output"
		failed=$((failed + 1))
	fi
}

new_repo() {
	mkdir -p "$1/src"
	git -C "$1" init -q
	[ -z "${2:-}" ] || printf 'lint:\n\t@echo ran >>linted; %s\n' "$2" >"$1/Makefile"
}

edit() {
	(cd "$session" && jq -n --arg file "$1" '{tool_input: {file_path: $file}}' |
		CLAUDE_PROJECT_DIR=$session sh "$script")
}
edit_without_a_path() { (cd "$session" && echo '{"tool_input":{}}' | CLAUDE_PROJECT_DIR=$session sh "$script"); }
linted() { [ -e "$1/linted" ] && echo yes || echo no; }

session=$root/session
new_repo "$session" 'echo session broke; exit 1'
expect 'an edit in the session repo reports its lint errors' 2 'session broke' edit "$session/src/a.txt"
expect 'the message names the repo' 2 "make lint failed in $session" edit "$session/src/a.txt"
expect 'without a file path the session repo is linted' 2 'session broke' edit_without_a_path
rm "$session/linted"

added="$root/added repo"
new_repo "$added" 'echo added broke; exit 1'
expect 'an edit in an added repo reports that repo' 2 'added broke' edit "$added/src/my file.txt"
expect 'the message names the added repo' 2 "make lint failed in $added" edit "$added/src/my file.txt"

passing=$root/passing
new_repo "$passing" true
expect 'a passing lint is silent' 0 '' edit "$passing/src/a.txt"
expect 'the passing repo was linted' 0 yes linted "$passing"

new_repo "$root/no-lint"
expect 'a repo without a lint target is skipped' 0 '' edit "$root/no-lint/src/a.txt"
mkdir "$root/plain"
expect 'a folder outside git is skipped' 0 '' edit "$root/plain/a.txt"
expect 'the session repo is not linted for other folders' 0 no linted "$session"

[ "$failed" -eq 0 ] && echo 'All passed.' && exit 0
echo "$failed failed."
exit 1
