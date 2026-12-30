#!/bin/sh

reviewer='wastack:pr-reviewer'
quality_bar=$(dirname "$0")/../skills/sdlc/quality.md
finding_start='^[[:space:]*-]*\['

block() {
	printf '%s\n' "$1" >&2
	exit 2
}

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

new_findings() {
	grep -E "$finding_start(critical|major|minor)\]"
}

findings() {
	grep -E "$finding_start(critical|major|minor|open|escalated)\]"
}

with_status() {
	grep -E "$finding_start($1)\]"
}

locations() {
	sed -nE 's/^[^`]*`([^`]+)`.*/\1/p'
}

has_line() {
	grep -Fxq -- "$1"
}

previous_review() {
	for ref in origin/HEAD origin/main origin/master; do
		base=$(git -C "$1" rev-parse --verify --quiet "$ref^{commit}") && break
	done
	git -C "$1" rev-list HEAD ${base:+"^$base"} | while IFS= read -r commit; do
		[ -s "$2/$commit.md" ] && printf '%s\n' "$commit" && break
	done
}

changed_since() {
	case $3 in
	*:[0-9]*) file=${3%:*} line=${3##*:} ;;
	*) file=$3 line='' ;;
	esac
	git -C "$1" diff --no-ext-diff --no-color -U3 "$2" "$4" -- ":(top,literal)$file" |
		awk -v line="${line%%[!0-9]*}" '
			/^@@ / {
				split(substr($3, 2), range, ",")
				count = range[2] == "" ? 1 : range[2]
				if (line == "" || count == 0 || (line >= range[1] + 0 && line < range[1] + count)) found = 1
			}
			END { exit !found }'
}

round_context() {
	cat <<EOF

If you were asked to review commits, this is a verification round, not a new review.
Previous report: $dir/$previous.md
Commits since that report: $previous..$head
Declined findings, with the reasons to check:
$(cat "$dir/$previous.declined" 2>/dev/null || echo 'None.')
EOF
}

start() {
	is_reviewer || exit 0
	cwd=$(field .cwd)
	dir=$(review_dir "$cwd") || exit 0
	head=$(git -C "$cwd" rev-parse --verify --quiet HEAD) || head=''
	previous=''
	[ -z "$head" ] || previous=$(previous_review "$cwd" "$dir")
	mkdir -p "$dir"
	printf '%s\n%s\n' "$head" "$previous" >"$dir/.pending-$(field .agent_id)"
	{
		quality
		[ -z "$previous" ] || round_context
	} | jq -Rs '{hookSpecificOutput: {hookEventName: "SubagentStart", additionalContext: .}}'
}

previous_problems() {
	before=$(cat "$dir/$previous.md")
	statuses=$(printf '%s\n' "$report" | with_status 'resolved|declined|open|escalated' | locations)
	kept=$(printf '%s\n' "$report" | with_status 'resolved|escalated' | locations)
	was_declined=$(printf '%s\n' "$before" | with_status declined | locations)
	was_escalated=$(printf '%s\n' "$before" | with_status escalated | locations)
	answered=$(printf '%s\n' "$report" | with_status 'resolved|declined|escalated' | locations)
	declines=$(sed -nE 's/^- `([^`]+)`: .*/\1/p' "$dir/$previous.declined" 2>/dev/null)

	expected=$(
		printf '%s\n' "$before" | findings | locations
		printf '%s\n' "$was_declined"
	)
	printf '%s\n' "$expected" | sed '/^$/d' | sort -u | while IFS= read -r location; do
		printf '%s\n' "$statuses" | has_line "$location" ||
			printf '%s\n' "- \`$location\` is in the previous report. Give it a status in \"Previous findings\", with the same location."
	done
	printf '%s\n' "$was_escalated" | sed '/^$/d' | while IFS= read -r location; do
		printf '%s\n' "$kept" | has_line "$location" ||
			printf '%s\n' "- \`$location\` was escalated. It stays [escalated] until it is [resolved]."
	done
	printf '%s\n' "$declines" | sed '/^$/d' | while IFS= read -r location; do
		printf '%s\n' "$answered" | has_line "$location" ||
			printf '%s\n' "- \`$location\` was declined by the author. Mark it [declined] if the reason holds, [escalated] if it doesn't, or [resolved]."
	done
	printf '%s\n' "$report" | with_status escalated | locations | while IFS= read -r location; do
		printf '%s\n%s\n' "$declines" "$was_escalated" | has_line "$location" ||
			printf '%s\n' "- \`$location\` was not declined by the author, so it can't be escalated. Mark it [resolved] or [open]."
	done
	printf '%s\n' "$report" | with_status declined | locations | while IFS= read -r location; do
		printf '%s\n%s\n' "$declines" "$was_declined" | has_line "$location" ||
			printf '%s\n' "- \`$location\` was not declined by the author. Mark it [resolved] or [open]."
	done
	printf '%s\n' "$report" | new_findings | with_status minor | locations | while IFS= read -r location; do
		changed_since "$cwd" "$previous" "$location" "$head" ||
			printf '%s\n' "- \`$location\` did not change since the previous report, so it can't get a new minor finding. Drop it, or point at the changed line that causes it."
	done
}

report_problems() {
	if [ "$(printf '%s\n' "$report" | score)" = 5 ]; then
		[ -z "$(printf '%s\n' "$report" | findings)" ]
	else
		[ -n "$(printf '%s\n' "$report" | findings)" ]
	fi || printf '%s\n' '- The score and the findings disagree. 5/5 means nothing is open, and any lower score needs at least one new, [open] or [escalated] finding.'
	printf '%s\n' "$report" | new_findings | grep -Ev "$finding_start(critical|major|minor)\] \[[a-z0-9-]+\] \`[^\`]+\`" | while IFS= read -r line; do
		printf '%s\n' "- This finding needs a category and a location, as in **[minor] [missing-test] \`file:line\`: problem**: $line"
	done
	printf '%s\n' "$report" | with_status 'critical|major|minor|open|escalated|declined' | locations | sort | uniq -d | while IFS= read -r location; do
		printf '%s\n' "- \`$location\` has more than one finding. Merge them, or point each new one at a different line."
	done
	[ -z "$previous" ] || previous_problems
}

keep_earlier_report() {
	[ -e "$dir/$head.md" ] || return 0
	n=1
	while [ -e "$dir/$head.$n.md" ]; do n=$((n + 1)); done
	mv "$dir/$head.md" "$dir/$head.$n.md"
	[ ! -e "$dir/$head.declined" ] || mv "$dir/$head.declined" "$dir/$head.$n.declined"
}

record() {
	is_reviewer || exit 0
	cwd=$(field .cwd)
	dir=$(review_dir "$cwd") || exit 0
	pending=$dir/.pending-$(field .agent_id)
	[ -f "$pending" ] || exit 0
	report=$(field '.tool_input.message // .last_assistant_message')
	head=$(sed -n 1p "$pending")
	previous=$(sed -n 2p "$pending")
	if printf '%s\n' "$report" | grep -Eq '^#+ Plan review'; then
		rm -f "$pending"
		exit 0
	fi
	if printf '%s\n' "$report" | grep -Eq '^#+ Confidence score: [1-5]/5'; then
		problems=$(report_problems)
	else
		problems='- It has no "### Confidence score: N/5" heading, or "### Plan review" if you were asked to review a plan.'
	fi
	if [ -n "$problems" ]; then
		[ "$(field .stop_hook_active)" = true ] && exit 0
		block "The report can't be saved:
$problems
Correct it and send the whole report again."
	fi
	[ -n "$head" ] || exit 0
	keep_earlier_report
	printf '%s\n' "$report" >"$dir/$head.md"
	rm -f "$pending"
}

decline() {
	location=$1 reason=$2
	[ -n "$location" ] && [ -n "$reason" ] || block 'Usage: review.sh decline <file:line> <reason that points to evidence>'
	dir=$(review_dir .) || block 'This is not a git repository.'
	previous=$(previous_review . "$dir")
	[ -n "$previous" ] || block 'There is no review of this change yet.'
	open=$(findings <"$dir/$previous.md")
	printf '%s\n' "$open" | locations | has_line "$location" ||
		block "No open finding at $location. Open findings:
$open"
	! printf '%s\n' "$open" | with_status escalated | locations | has_line "$location" ||
		block 'The reviewer already rejected this decline. Ask the user.'
	declines=$dir/$previous.declined
	! grep -Fq -- "- \`$location\`: " "$declines" 2>/dev/null || block "$location is already declined."
	printf '%s\n' "- \`$location\`: $(printf '%s' "$reason" | tr '\n' ' ')" >>"$declines"
	echo "Declined $location. The next review accepts or escalates it."
}

unsettled_findings() {
	new_findings <"$1" | while IFS= read -r line; do
		category=$(printf '%s\n' "$line" | sed -nE "s/$finding_start[a-z]+\] \[([a-z0-9-]+)\].*/\1/p")
		[ -n "$category" ] || continue
		[ -e "$dir/.settled-$category" ] && [ ! "$1" -nt "$dir/.settled-$category" ] ||
			printf '%s %s\n' "$category" "$line"
	done
}

recurring() {
	threshold=${1:-${WASTACK_RECURRING_REVIEWS:-3}}
	dir=$(review_dir .) || block 'This is not a git repository.'
	repeated=$(
		for saved in "$dir"/*.md; do
			[ ! -f "$saved" ] || unsettled_findings "$saved" | cut -d ' ' -f 1 | sort -u
		done | sort | uniq -c | awk -v threshold="$threshold" '$1 >= threshold { print $2, $1 }'
	)
	[ -n "$repeated" ] || {
		echo "No category appears in $threshold or more reviews."
		return
	}
	printf '%s\n' "$repeated" | while read -r category count; do
		printf '%s: %s reviews\n' "$category" "$count"
		for saved in "$dir"/*.md; do
			unsettled_findings "$saved" | sed -n "s/^$category //p"
		done
	done
}

quality() {
	cat "$quality_bar"
}

settle() {
	printf '%s\n' "$1" | grep -Eq '^[a-z0-9-]+$' || block 'Usage: review.sh settle <category>'
	dir=$(review_dir .) || block 'This is not a git repository.'
	mkdir -p "$dir"
	touch "$dir/.settled-$1"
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

stamped() {
	sed -n "s/^$1=//p" "$root/evidence/.verified"
}

require_verification() {
	if [ ! -e "$root/evidence/.verified" ]; then
		problem='there is no evidence/.verified'
	elif [ "$(stamped result)" = running ]; then
		problem="the last run didn't finish"
	elif [ "$(stamped commit)" != "$head" ]; then
		problem='the last run was on a different commit'
	elif [ "$(stamped status)" != 0 ]; then
		problem='the last run failed'
	elif [ "$(stamped result)" != verified ]; then
		problem='the last run had uncommitted changes'
	else
		return 0
	fi
	block "This commit isn't verified: $problem.

Commit everything, run make verify in $root, and summarize what it wrote to evidence/. If it passes but writes no evidence/.verified, the Makefile's verify target is out of date: ask the user to run /wastack:init to update it."
}

note_missing_verification() {
	jq -n --arg note "$root has no verify/verify.sh, so nothing verified this push. Tell the user, and offer to write it." \
		'{systemMessage: $note, hookSpecificOutput: {hookEventName: "PreToolUse", additionalContext: $note}}'
}

check_pushed_ref() {
	source=${1#+}
	case $source in
	:) ;;
	:*) return ;;
	*) [ "$(git -C "$target" rev-parse --verify --quiet "${source%%:*}^{commit}")" = "$head" ] && pushes_head=yes && return ;;
	esac
	block "Only the commit that is checked out can be checked, and '$1' isn't it. Check out what you want to push, verify and review it there, then push it by its plain name."
}

check_push() {
	remote='' refs='' deletes='' takes_value='' pushes_head=''
	while [ $# -gt 0 ] && [ "$1" != push ]; do shift; done
	[ $# -gt 0 ] || block "This push can't be checked. Write it as a plain git push <remote> <branch>."
	shift
	for word in "$@"; do
		if [ -n "$takes_value" ]; then
			takes_value=''
			continue
		fi
		case $word in
		-o | --push-option) takes_value=yes ;;
		-d | --delete) deletes=yes ;;
		-u | --set-upstream | -f | --force | --force-with-lease | --force-with-lease=* | --force-if-includes) ;;
		-n | --dry-run | -q | --quiet | -v | --verbose | --progress | --porcelain | --atomic | --follow-tags | --push-option=* | tag) ;;
		-*) block "$word isn't an option this check allows, because it could push commits that were never verified or reviewed. Leave it out, and name each branch or tag to push." ;;
		*) if [ -z "$remote" ]; then remote=$word; else refs="$refs $word"; fi ;;
		esac
	done
	[ -z "$deletes" ] || return 0
	for ref in $refs; do check_pushed_ref "$ref"; done
	[ -z "$refs" ] || return 0
	[ "$(git -C "$target" config push.default)" != matching ] ||
		block 'push.default is matching, so this pushes every matching branch. Name the branch instead.'
	pushes_head=yes
}

push_folder() {
	field '.tool_input.command
		| gsub("\\\\\n"; " ")
		| "(?:\"[^\"]+\"|\u0027[^\u0027]+\u0027|[^\\s;&|()<>\"\u0027]+)" as $word
		| "(?:\"[^\"$`]*\"|\u0027[^\u0027]*\u0027|[^\\s;&|()<>\"\u0027$`])+" as $literal
		| ("[ \\t]*(?:[0-9]?>&[0-9]|(?:&|[0-9])?>>?[ \\t]*" + $literal + ")") as $redirect
		| capture("\\A\\s*(?:cd\\s+(?<cd>" + $word + ")\\s*(?:&&|;|\\n)\\s*git|git\\s+-C\\s+(?<flag>" + $word + ")|git)"
			+ "(?:\\s+--no-pager)?\\s+push"
			+ "(?:[ \\t]+" + $literal + "|" + $redirect + ")*"
			+ "(?:[ \\t]*\\|\\s*(?:cat|grep|head|tail)(?:[ \\t]+" + $literal + ")*)*\\s*\\z")
		| (.cd // .flag // ".")
		| gsub("\\A[\"\u0027]|[\"\u0027]\\z"; "")'
}

push_arguments() {
	field '.tool_input.command
		| gsub("\\\\\n"; " ")
		| gsub("[\"\u0027](?<word>[[:alnum:]_./:+@-]+)[\"\u0027]"; .word)
		| gsub("\"[^\"]*\"|\u0027[^\u0027]*\u0027"; "Q")' |
		sed -E 's/&?[0-9]*[<>]+&?[[:space:]]*[^[:space:];&|)]*/ /g' |
		grep -oE "${git_command}push([[:space:]][^;&|)]*)?" | head -n 1
}

gate() {
	plain=$(field '.tool_input.command | gsub("\\\\\n"; " ") | gsub("\"[^\"]*\"|\u0027[^\u0027]*\u0027"; "Q")')
	git_command='(^|[^[:alnum:]_.-])git([[:space:]]+((-[Cc]|--(git-dir|work-tree|namespace|config-env|attr-source))[[:space:]]+[^[:space:]]+|-[^[:space:]]+))*[[:space:]]+'
	printf '%s\n' "$plain" | grep -Eq "${git_command}push([[:space:];&|)<>]|\$)" || exit 0

	folder=$(push_folder)
	[ -n "$folder" ] ||
		block "Run git push as its own command, with every name written out, so the commit it pushes can be checked first. At most, put one 'cd <folder> &&' before it, or use 'git -C <folder> push', and redirect the output or pipe it to cat, grep, head or tail."

	cwd=$(field .cwd)
	case $folder in
	'~') target=$HOME ;;
	'~/'*) target=$HOME/${folder#'~/'} ;;
	/*) target=$folder ;;
	*) target=$cwd/$folder ;;
	esac

	dir=$(review_dir "$target") || block "Can't find the repository in $target, so this push can't be checked. Write the folder's full path."
	head=$(git -C "$target" rev-parse --verify --quiet HEAD) || block "$target has no commit checked out, so this push can't be checked."
	set -f
	check_push $(push_arguments)
	set +f
	[ -n "$pushes_head" ] || exit 0
	root=$(git -C "$target" rev-parse --show-toplevel 2>/dev/null)
	[ ! -f "$root/verify/verify.sh" ] || require_verification

	review=$dir/$head.md
	[ -s "$review" ] || block 'Run the pr-reviewer agent on these changes before pushing.'

	open=$(findings <"$review")
	if [ "$(score <"$review")" = 5 ] && [ -z "$open" ]; then
		[ -f "$root/verify/verify.sh" ] || note_missing_verification
		exit 0
	fi
	block "The review scored this $(score <"$review")/5, so it can't be pushed yet.

Why: $(reason <"$review")

Open findings:
$open

Fix every finding in a new commit, or decline it with evidence as the sdlc skill describes, then run the pr-reviewer agent again. If a finding is escalated, or you can't fix it, stop and ask the user. The full review is in $review"
}

case $1 in
decline | recurring | settle | quality)
	command=$1
	shift
	"$command" "${1:-}" "${2:-}"
	;;
start | record | readonly | gate)
	command -v jq >/dev/null 2>&1 || {
		[ "$1" = gate ] && block 'The pre-push review check needs jq. Ask the user to install it.'
		exit 0
	}
	input=$(cat)
	case $1 in
	start) start ;;
	record) record ;;
	readonly) readonly_git ;;
	gate) gate ;;
	esac
	;;
esac
