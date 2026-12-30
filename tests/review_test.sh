#!/bin/sh
set -u

makefile=${INIT_MAKEFILE:-$(cd "$(dirname "$0")/.." && pwd)/claude-plugin/skills/init/files/Makefile}
script=${REVIEW_SCRIPT:-$(cd "$(dirname "$0")/.." && pwd)/claude-plugin/scripts/review.sh}
shell=${TEST_SHELL:-sh}
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT

pass() { printf 'ok    %s\n' "$1"; }
fail() { printf 'FAIL  %s\n%s\n' "$1" "$output"; }

expect() {
	name=$1 want=$2 text=$3
	shift 3
	output=$("$@" 2>&1)
	got=$?
	if [ "$got" -eq "$want" ] && printf '%s\n' "$output" | grep -qF -- "$text"; then pass "$name"; else fail "$name (exit $got, wanted $want with: $text)"; fi
}

event() {
	jq -n --arg cwd "$repo" --arg message "${2:-}" --argjson retry "${3:-false}" \
		'{cwd: $cwd, agent_id: "a1", agent_type: "wastack:pr-reviewer", last_assistant_message: $message, stop_hook_active: $retry}' |
		"$shell" "$script" "$1"
}
bash_event() {
	jq -n --arg cwd "$repo" --arg command "$2" --arg type "${3:-}" \
		'{cwd: $cwd, agent_type: $type, tool_input: {command: $command}}' | "$shell" "$script" "$1"
}
gate() { bash_event gate "${1:-git push}"; }
start() { event start; }
record() { event record "$@"; }
round() { start >/dev/null && record "$1"; }
cli() { (cd "$repo" && "$shell" "$script" "$@" </dev/null); }
commit() { git -C "$repo" add -A && git -C "$repo" commit -qm "$1"; }

report() {
	printf '### Summary\n\nx\n\n### Confidence score: %s/5\n\nBecause.\n\n### Previous findings\n\n%s\n\n### Findings\n\n%s\n\n### Files\n' "$1" "$2" "$3"
}

new_repo() {
	repo=$(mktemp -d "$root/repo.XXXXXX")
	git -C "$repo" init -q -b main
	git -C "$repo" config user.email test@example.com
	git -C "$repo" config user.name test
	git -C "$repo" config core.hooksPath /dev/null
	seq 1 40 >"$repo/a.txt"
	echo base >"$repo/b.txt"
	commit base
	git -C "$repo" update-ref refs/remotes/origin/main HEAD
	echo change >>"$repo/b.txt"
	commit change
}
fix() {
	sed -i.bak '20s/.*/fixed/' "$repo/a.txt" && rm "$repo/a.txt.bak"
	commit fix
}

minor='**[minor] [missing-test] `b.txt:2`: no test**'
major='**[major] [unchecked-error] `b.txt:1`: ignored error**'
resolved='**[resolved] [minor] [missing-test] `b.txt:2`: no test**'
declined='**[declined] [minor] [missing-test] `b.txt:2`: no test**'
escalated='**[escalated] [minor] [missing-test] `b.txt:2`: no test**'
open='**[open] [minor] [missing-test] `b.txt:2`: no test**'

test_first_and_second_round() {
	new_repo
	expect 'push without a review is blocked' 2 'Run the pr-reviewer agent' gate
	expect 'other git commands pass' 0 '' gate 'git status'
	expect 'push with a commit is blocked' 2 'as its own command' gate 'git commit -m x && git push'
	expect 'reviewer may run git diff' 0 '"allow"' bash_event readonly 'git diff a..b' wastack:pr-reviewer
	expect 'reviewer may not write' 2 'read-only' bash_event readonly 'rm -rf x' wastack:pr-reviewer
	expect 'the author can print the quality bar' 0 'unchecked-error' cli quality
	expect 'round 1 gets the quality bar' 0 'unchecked-error' start
	output=$(start)
	if printf '%s' "$output" | grep -q 'verification round'; then fail 'round 1 is a full review'; else pass 'round 1 is a full review'; fi
	expect 'report without a score is rejected' 2 'Confidence score' record 'nothing'
	expect 'score 5 with a finding is rejected' 2 'disagree' record "$(report 5 '' "$minor")"
	expect 'score 4 without a finding is rejected' 2 'disagree' record "$(report 4 '' 'No findings.')"
	expect 'finding without a category is rejected' 2 'category' record "$(report 4 '' '**[minor] `b.txt:2`: no test**')"
	expect 'two findings at one location are rejected' 2 'more than one' record "$(report 3 '' "$minor
**[major] [logic] \`b.txt:2\`: x**")"
	expect 'round 1 accepts a finding anywhere' 0 '' record "$(report 4 '' "$minor")"
	expect 'push with an open finding is blocked' 2 'b.txt:2' gate

	fix
	expect 'round 2 is a verification round' 0 'verification round' start
	expect 'dropping a previous finding is rejected' 2 'b.txt:2' record "$(report 5 '' 'No findings.')"
	expect 'open finding with score 5 is rejected' 2 'disagree' record "$(report 5 "$open" 'No findings.')"
	expect 'escalated without a decline is rejected' 2 'was not declined' record "$(report 4 "$escalated" 'No findings.')"
	expect 'declined without a decline is rejected' 2 'was not declined' record "$(report 5 "$declined" 'No findings.')"
	expect 'minor on an unchanged file is rejected' 2 'did not change' record "$(report 4 "$resolved" '**[minor] [naming] `b.txt:1`: x**')"
	expect 'minor on unchanged lines is rejected' 2 'did not change' record "$(report 4 "$resolved" '**[minor] [naming] `a.txt:2`: x**')"
	record "$(report 5 '' 'No findings.')" true >/dev/null 2>&1
	expect 'an invalid report is never saved, even on retry' 2 'Run the pr-reviewer agent' gate
	expect 'resolved finding reaches 5/5 in two rounds' 0 '' record "$(report 5 "$resolved" 'No findings.')"
	expect 'push goes through' 0 '' gate
}

test_minor_findings_need_a_change() {
	new_repo
	round "$(report 4 '' "$minor")"
	fix
	start >/dev/null
	expect 'minor on changed lines is allowed' 0 '' record "$(report 4 "$resolved" '**[minor] [naming] `a.txt:20`: x**')"
	fix2() { echo more >>"$repo/b.txt"; commit more; }
	fix2
	start >/dev/null
	expect 'major on unchanged code is allowed' 0 '' record "$(report 3 '**[resolved] [minor] [naming] `a.txt:20`: x**' '**[major] [logic] `a.txt:2`: x**')"
}

test_accepted_decline() {
	new_repo
	round "$(report 3 '' "$minor
$major")"
	expect 'decline needs a reason' 2 'Usage' cli decline b.txt:2
	expect 'decline needs an open finding' 2 'No open finding' cli decline c.txt:9 'because'
	expect 'decline is saved' 0 'b.txt:2' cli decline b.txt:2 'validated in a.txt:3'
	expect 'a finding is declined once' 2 'already declined' cli decline b.txt:2 'again'
	expect 'decline alone does not open the gate' 2 'b.txt:2' gate
	expect 'reviewer is told about declines' 0 'validated in a.txt:3' start
	expect 'every previous finding needs a status' 2 'b.txt:1' record "$(report 5 "$declined" 'No findings.')"
	expect 'accepted decline on the same commit is recorded' 0 '' record "$(report 3 "$declined
**[open] [major] [unchecked-error] \`b.txt:1\`: ignored error**" 'No findings.')"
	expect 'the earlier report for the commit is kept' 0 'missing-test' cat "$repo/.git/agent-review/$(git -C "$repo" rev-parse HEAD).1.md"
	fix
	start >/dev/null
	expect 'accepted declines must be carried forward' 2 'b.txt:2' record "$(report 5 '**[resolved] [major] [unchecked-error] `b.txt:1`: x**' 'No findings.')"
	expect 'accepted decline counts as resolved' 0 '' record "$(report 5 "$declined
**[resolved] [major] [unchecked-error] \`b.txt:1\`: x**" 'No findings.')"
	expect 'push goes through with an accepted decline' 0 '' gate
}

test_escalated_decline() {
	new_repo
	round "$(report 4 '' "$minor")"
	cli decline b.txt:2 'nonsense' >/dev/null
	start >/dev/null
	expect 'a decline must be accepted or escalated' 2 'was declined by the author' record "$(report 4 "$open" 'No findings.')"
	expect 'escalated decline with score 5 is rejected' 2 'disagree' record "$(report 5 "$escalated" 'No findings.')"
	expect 'escalated decline is recorded' 0 '' record "$(report 4 "$escalated" 'No findings.')"
	expect 'push stays blocked' 2 'escalated' gate
	expect 'an escalated finding cannot be declined again' 2 'Ask the user' cli decline b.txt:2 'please'
	fix
	start >/dev/null
	expect 'a new finding cannot share an escalated location' 2 'more than one' record "$(report 3 "$escalated" '**[major] [logic] `b.txt:2`: x**')"
	expect 'a new finding can replace a resolved one' 0 '' record "$(report 3 "$resolved" '**[major] [logic] `b.txt:2`: x**')"
	git -C "$repo" commit -q --allow-empty -m again
	rm "$repo/.git/agent-review/$(git -C "$repo" rev-parse HEAD~1).md"
	start >/dev/null
	expect 'an escalated finding stays escalated' 2 'escalated' record "$(report 4 "$open" 'No findings.')"
}

test_new_change_and_plan_review() {
	new_repo
	round "$(report 5 '' 'No findings.')"
	git -C "$repo" update-ref refs/remotes/origin/main HEAD
	fix
	output=$(start)
	if printf '%s' "$output" | grep -q 'verification round'; then fail 'a merged change starts a new review'; else pass 'a merged change starts a new review'; fi
	plan='### Plan review

x

### Concerns

No concerns.'
	expect 'a plan review is accepted' 0 '' record "$plan"
	expect 'a plan review does not open the gate' 2 'Run the pr-reviewer agent' gate
}

reviewed() { round "$(report 5 '' 'No findings.')"; }
verify() { make --no-print-directory -C "$repo" verify; }
stamp() { cat "$repo/evidence/.verified"; }

new_verified_repo() {
	new_repo
	mkdir "$repo/verify"
	cp "$makefile" "$repo/Makefile"
	echo evidence/ >"$repo/.gitignore"
	printf '#!/bin/sh\necho checked\nexit "$(cat outcome)"\n' >"$repo/verify/verify.sh"
	chmod +x "$repo/verify/verify.sh"
	echo 0 >"$repo/outcome"
	commit verify
	reviewed
}

test_verification() {
	new_repo
	reviewed
	expect 'a repo without verify.sh can push, with a note' 0 'no verify/verify.sh' gate

	new_verified_repo
	expect 'push without evidence is blocked' 2 'make verify' gate
	expect 'an outdated Makefile is explained' 2 '/wastack:init' gate
	expect 'verify passes' 0 'checked' verify
	expect 'the stamp has the commit' 0 "commit=$(git -C "$repo" rev-parse HEAD)" stamp
	expect 'the stamp says verified' 0 'result=verified' stamp
	expect 'push with fresh evidence goes through' 0 '' gate
	other=$repo
	new_verified_repo
	expect 'the pushed repo is the one checked' 0 '' gate "git -C $other push"
	expect 'the session repo is still blocked' 2 'make verify' gate

	echo change >>"$repo/b.txt"
	expect 'verify still passes on uncommitted changes' 0 'uncommitted' verify
	expect 'uncommitted changes are not verified' 0 'result=not-verified' stamp
	expect 'push after a dirty run is blocked' 2 'uncommitted changes' gate
	commit later
	reviewed
	verify >/dev/null 2>&1
	expect 'a clean run opens the gate again' 0 '' gate
	fix
	reviewed
	expect 'evidence from an older commit is blocked' 2 'different commit' gate

	echo 3 >"$repo/outcome"
	commit broken
	reviewed
	expect 'a failing verify fails make' 2 'checked' verify
	expect 'the stamp has the exit status' 0 'status=3' stamp
	expect 'push after a failed run is blocked' 2 'failed' gate
	printf '#!/bin/sh\necho x >>b.txt\n' >"$repo/verify/verify.sh"
	commit self-changing
	verify >/dev/null 2>&1
	expect 'a verify that changes tracked files is not verified' 0 'dirty=yes' stamp

	printf '#!/bin/sh\ngit commit -q --allow-empty -m moved\n' >"$repo/verify/verify.sh"
	git -C "$repo" checkout -q b.txt
	commit self-committing
	verify >/dev/null 2>&1
	expect 'a commit made during the run is not verified' 0 'result=not-verified' stamp

	printf '#!/bin/sh\n[ ! -e evidence/interrupt ] || kill -9 "$PPID"\n' >"$repo/verify/verify.sh"
	commit interruptible
	reviewed
	verify >/dev/null 2>&1
	expect 'the first run opens the gate' 0 '' gate
	touch "$repo/evidence/interrupt"
	verify >/dev/null 2>&1
	expect 'an interrupted run does not keep the earlier result' 2 "the last run didn't finish" gate
}

test_pushed_commit() {
	new_verified_repo
	git -C "$repo" branch other HEAD~1
	git -C "$repo" tag old HEAD~1
	git -C "$repo" tag new HEAD
	verify >/dev/null 2>&1
	for allowed in 'git push origin main' 'git push -u origin HEAD' 'git push origin HEAD:other' 'git push origin "main"' \
		'git push -o ci.skip origin +main:main 2>&1 | tail -n 3' 'git push --force-with-lease origin main > out.txt' \
		'git push origin tag new' 'git push --follow-tags' 'git push -f origin main | grep -v remote | tail -n 3' \
		'git push --force-with-lease=main origin main 2>/dev/null' 'git push -o "a b" origin main &>out.txt' 'git --no-pager push -n'; do
		expect "allowed: $allowed" 0 '' gate "$allowed"
	done
	for blocked in 'git push origin other' 'git push origin other:main' 'git push origin main other' 'git push origin old' \
		'git push origin :'; do
		expect "blocked: $blocked" 2 'the commit that is checked out' gate "$blocked"
	done
	verified=$repo
	mkdir "$root/not-git"
	new_verified_repo
	unverified=$repo
	repo=$verified
	for command in "git -C $unverified push origin main && git -C $verified push origin main" \
		'git push origin main && git push origin other' "git -C $verified status && git -C $unverified push" \
		"cd $verified && git -C ../x push" "(cd $verified; git status); git push" "git --git-dir=$unverified/.git push" \
		"GIT_DIR=$unverified/.git git push" "git -c a=b -C $unverified push" 'git push origin $BRANCH' \
		'git push origin "$(git branch --show-current)"' 'git push origin `git branch`' 'git pull && git push' \
		'git push;git push origin other' "git push;git -C $unverified push" 'git push && echo done' 'git push origin main && cd /tmp' \
		"git push; git -C $verified status" 'git push & git push origin other' 'git push | sh' 'git push > $(git push origin other)' \
		"git --git-dir $unverified/.git push" "git --work-tree /tmp push" '/usr/bin/git push origin other' '(git push)' 'git -c push.default=matching push'; do
		expect "blocked: $command" 2 'as its own command' gate "$command"
	done
	expect 'git stash push is not a push' 0 '' gate 'git --no-pager stash push && git log'
	repo=$unverified
	expect 'the session repo is checked' 2 'make verify' gate 'cd . && git push'
	for command in "cd $verified && git push" "cd '$verified'; git push origin main" "git -C \"$verified\" push" "cd ../$(basename "$verified") && git push"; do
		expect "checked in the named repo: $command" 0 '' gate "$command"
	done
	expect 'a folder that is not a repository is blocked' 2 'find the repository' gate "cd $root/not-git && git push"
	expect 'a folder in a variable is blocked' 2 'find the repository' gate 'cd $DIR && git push'
	repo=$verified
	expect 'a continued line is one push' 0 '' gate 'git push \
		origin main'
	expect 'a continued line is checked' 2 'the commit that is checked out' gate 'git push origin \
		other'
	expect 'a push split after git is checked' 2 'the commit that is checked out' gate 'git \
		push origin other'
	expect 'a push on a second line is blocked' 2 'as its own command' gate 'git push origin main
git push origin other'
	expect 'a command on the next line is blocked' 2 'as its own command' gate 'git push origin main
echo other'
	for option in --all --branches --mirror --tags --tag --al --mirr '"--tags"' '--ta"gs"' --prune --no-verify --repo=x -fu; do
		expect "blocked: git push $option" 2 "isn't an option this check allows" gate "git push $option origin"
	done
	git -C "$repo" config push.default matching
	expect 'blocked: push.default=matching' 2 'push.default' gate 'git push origin'
	git -C "$repo" config --unset push.default
	fix
	for deletion in 'git push origin :other' 'git push origin --delete other' 'git push -d origin other'; do
		expect "deleting needs no review: $deletion" 0 '' gate "$deletion"
	done
	expect 'a deletion does not cover a second push' 2 'as its own command' gate 'git push origin :other && git push origin main'
}

test_without_jq() {
	new_repo
	round "$(report 4 '' "$minor")"
	mkdir "$root/no-jq"
	for tool in sh bash git sed grep cat tr dirname awk; do ln -s "$(command -v "$tool")" "$root/no-jq/$tool"; done
	expect 'quality works without jq' 0 'unchecked-error' env PATH="$root/no-jq" "$shell" "$script" quality
	PATH=$root/no-jq cli decline b.txt:2 'validated in a.txt:3' >/dev/null
	expect 'decline works without jq' 0 'validated in a.txt:3' cat "$repo/.git/agent-review/$(git -C "$repo" rev-parse HEAD).declined"
	expect 'push is blocked without jq' 2 'needs jq' env PATH="$root/no-jq" "$shell" "$script" gate
}

test_recurring_categories() {
	new_repo
	round "$(report 4 '' "$minor")"
	for n in 2 3; do
		expect "nothing recurs before review $n" 0 'No category' cli recurring
		echo "$n" >>"$repo/b.txt"
		commit "c$n"
		round "$(report 4 "$resolved" "**[minor] [missing-test] \`b.txt:$((n + 1))\`: x**")" >/dev/null 2>&1 ||
			round "$(report 4 "**[resolved] [minor] [missing-test] \`b.txt:$n\`: x**" "**[minor] [missing-test] \`b.txt:$((n + 1))\`: x**")"
	done
	expect 'three reviews make a category recurring' 0 'missing-test: 3 reviews' cli recurring
	expect 'the threshold is an argument' 0 'No category' cli recurring 4
	expect 'the threshold is a setting' 0 'No category' env WASTACK_RECURRING_REVIEWS=4 sh -c "cd '$repo' && $shell '$script' recurring </dev/null"
	expect 'a category can be settled' 0 '' cli settle missing-test
	expect 'a settled category starts counting again' 0 'No category' cli recurring
	for n in 4 5 6; do
		echo "$n" >>"$repo/b.txt"
		commit "c$n"
		round "$(report 4 "**[resolved] [minor] [missing-test] \`b.txt:$n\`: x**" "**[minor] [missing-test] \`b.txt:$((n + 1))\`: x**")"
	done
	expect 'later findings are listed' 0 'b.txt:7' cli recurring
	if printf '%s' "$output" | grep -q 'b.txt:4'; then fail 'settled findings are not listed'; else pass 'settled findings are not listed'; fi
}

for test in test_first_and_second_round test_minor_findings_need_a_change test_accepted_decline test_escalated_decline test_new_change_and_plan_review test_verification test_pushed_commit test_without_jq test_recurring_categories; do
	"$test" >"$root/$test.log" 2>&1 &
done
wait
cat "$root"/*.log
if grep -q '^FAIL' "$root"/*.log; then
	echo "$(cat "$root"/*.log | grep -c '^FAIL') failed."
	exit 1
fi
echo 'All passed.'
