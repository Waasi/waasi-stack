#!/bin/sh

reviewer='wastack:pr-reviewer'

block() {
	printf '%s\n' "$1" >&2
	exit 2
}

command -v jq >/dev/null 2>&1 || {
	[ "$1" = gate ] && block 'The pre-push review check needs jq. Ask the user to install it.'
	exit 0
}

input=$(cat)

field() {
	printf '%s' "$input" | jq -r "$1 // empty"
}

is_reviewer() {
	[ "$(field .agent_type)" = "$reviewer" ]
}

review_dir() {
	common=$(git -C "$1" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || return 1
	printf '%s/agent-review' "$common"
}

score() {
	sed -nE 's|^#+ Confidence score: ([1-5])/5.*|\1|p' | head -n 1
}

reason() {
	awk '/^#+ Confidence score:/ { on = 1; next } /^#/ { on = 0 } on && NF'
}

findings() {
	grep -E '^[[:space:]*-]*\[(critical|major|minor)\]'
}

start() {
	is_reviewer || exit 0
	cwd=$(field .cwd)
	dir=$(review_dir "$cwd") || exit 0
	mkdir -p "$dir"
	git -C "$cwd" rev-parse HEAD >"$dir/.pending-$(field .agent_id)"
}

record() {
	is_reviewer || exit 0
	dir=$(review_dir "$(field .cwd)") || exit 0
	pending=$dir/.pending-$(field .agent_id)
	[ -f "$pending" ] || exit 0
	report=$(field '.tool_input.message // .last_assistant_message')
	if ! printf '%s\n' "$report" | grep -Eq '^#+ Confidence score: [1-5]/5'; then
		[ "$(field .stop_hook_active)" = true ] && exit 0
		block 'The report has no "### Confidence score: N/5" heading. Send the whole report again in the required format.'
	fi
	if [ "$(printf '%s\n' "$report" | score)" = 5 ]; then
		[ -z "$(printf '%s\n' "$report" | findings)" ]
	else
		[ -n "$(printf '%s\n' "$report" | findings)" ]
	fi || {
		[ "$(field .stop_hook_active)" = true ] ||
			block 'The score and the findings disagree. 5/5 means no findings, and any lower score needs at least one, written as "**[critical|major|minor] `file:line`: problem**". Send the whole corrected report again.'
	}
	printf '%s\n' "$report" >"$dir/$(cat "$pending").md"
	rm -f "$pending"
}

readonly_git() {
	is_reviewer || exit 0
	verdict=$(printf '%s' "$input" | jq -r '
		.tool_input.command
		| (if test("\"") then . else gsub("\u0027[^\u0027]*\u0027"; "Q") end)
		| if test("^git (diff|log|show|blame|status|grep|ls-files|ls-tree|cat-file|rev-parse|rev-list|merge-base|shortlog|describe)( |$)")
			and (test("[;&|<>`$\\\\\n]|--output|--open-files| -O|--ext-diff") | not)
		then "allow" else "deny" end')
	[ "$verdict" = allow ] ||
		block 'The reviewer is read-only. Run one plain read-only git command, with no pipes, redirects or cd. Use Read, Grep and Glob for files.'
	printf '%s\n' '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"allow","permissionDecisionReason":"Read-only git command"}}'
}

gate() {
	plain=$(field '.tool_input.command | gsub("\\\\\n"; " ") | gsub("\"[^\"]*\"|\u0027[^\u0027]*\u0027"; "Q")')
	git_command='(^|[^[:alnum:]_./-])git([[:space:]]+(-[Cc][[:space:]]+[^[:space:]]+|--?[^[:space:]]+))*[[:space:]]+'
	printf '%s\n' "$plain" | grep -Eq "${git_command}push([[:space:];&|)]|\$)" || exit 0

	if printf '%s\n' "$plain" | grep -Eq "${git_command}(commit|merge|rebase|cherry-pick|revert|am|pull|reset|checkout|switch)([[:space:];&|)]|\$)"; then
		block 'Run git push as its own command. This one can also change which commit is pushed, so the review cannot be checked first.'
	fi

	cwd=$(field .cwd)
	target=$(field '.tool_input.command
		| [match("(?:^|[\\s;&|(])(?:cd|git\\s+-C)\\s+(?:\"([^\"]+)\"|\u0027([^\u0027]+)\u0027|([^\\s;&|)]+))"; "g")
			| .captures | map(.string) | map(select(. != null)) | first]
		| last')
	case $target in
	'') target=$cwd ;;
	'~') target=$HOME ;;
	'~/'*) target=$HOME/${target#'~/'} ;;
	/*) ;;
	*) target=$cwd/$target ;;
	esac

	dir=$(review_dir "$target") || exit 0
	head=$(git -C "$target" rev-parse --verify --quiet HEAD) || exit 0
	review=$dir/$head.md
	[ -s "$review" ] || block 'Run the pr-reviewer agent on these changes before pushing.'

	open=$(findings <"$review")
	[ "$(score <"$review")" = 5 ] && [ -z "$open" ] && exit 0
	block "The review scored this $(score <"$review")/5, so it can't be pushed yet.

Why: $(reason <"$review")

Open findings:
$open

Fix every finding, commit, and run the pr-reviewer agent again. If you think a finding is wrong, or can't fix it, stop and ask the user. The full review is in $review"
}

case $1 in
start) start ;;
record) record ;;
readonly) readonly_git ;;
gate) gate ;;
esac
