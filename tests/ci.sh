#!/usr/bin/env bash
# The GitHub pull request check and /oomm comment commands, run locally against a bare "remote".
# Usage: bash tests/ci.sh
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"
R=$W/repo; new_repo "$R"; cd "$R" || exit 1
mkdir -p src; echo x > src/a.js
jq '.initialized=true | .team.mode="team" | .team.members=[{"name":"Dev One","email":"dev@x.io","github":"devone","roles":["developer"]},{"name":"Pat Owner","email":"po@x.io","github":"@PatO","roles":["product-owner"]},{"name":"Lee Lead","email":"lead@x.io","github":"lee","roles":["tech-lead"]}]' .oomm/config.json > c && mv c .oomm/config.json
git add -A; git commit -qm init
git init -q --bare -b main "$R-remote.git"; git remote add origin "$R-remote.git"; git push -q origin main; git fetch -q origin
cp -R "$R" "$R-base"
export OOMM_ROOT="$R" OOMM_CONFIG="$R-base/.oomm/config.json" OOMM_BIN="$R-base/.oomm/oomm.sh" CI=true
export GITHUB_REPOSITORY=x/y PR_NUMBER=7 HEAD_REF=feature/f1 BASE_REF=main GH_TOKEN=
git switch -qc feature/f1
$B .oomm/oomm.sh new F-1 feature "Export" >/dev/null
for d in requirement spec; do touch docs/work/F-1/$d.md; done; $B .oomm/oomm.sh advance F-1 >/dev/null
echo y > src/a.js; git add -A; git commit -qm wip; git push -q origin feature/f1
st=$(PR_AUTHOR=devone $B $R-base/.oomm/ci/oomm-pr-status.sh); rc=$?
t "pr-status fails: code without approvals" 1 "$rc"
t "pr-status explains" 1 "$(echo "$st" | grep -c 'without the approvals')"
# the process comes from the default branch: a pull request can't switch off its own gates
jq '.process.gates = [] | .process.tiers.feature = ["implement", "review"]' .oomm/config.json > c && mv c .oomm/config.json; git commit -qam "no gates"
t "PR can't switch off its own gates" 1 "$(PR_AUTHOR=devone $B $R-base/.oomm/ci/oomm-pr-status.sh | grep -c 'without the approvals')"
t "(control: with those rules the code would pass)" 0 "$(OOMM_CONFIG="$R/.oomm/config.json" PR_AUTHOR=devone $B $R-base/.oomm/ci/oomm-pr-status.sh | grep -c 'without the approvals')"
git revert --no-edit HEAD >/dev/null
t "pr-status skips bots" 0 "$(PR_AUTHOR='dependabot[bot]' $B $R-base/.oomm/ci/oomm-pr-status.sh >/dev/null; echo $?)"
t "pr-status checks other bots (AI agents open PRs as bots)" 1 "$(PR_AUTHOR='copilot-swe-agent[bot]' $B $R-base/.oomm/ci/oomm-pr-status.sh >/dev/null; echo $?)"
# a stand-in gh records what the scripts ask GitHub to do
# Pull request comments: comments.json (GitHub's GraphQL answer) goes through the script's own --jq filter;
# without it, comments.tsv is returned as already filtered ("login<TAB>first line").
mkdir -p "$W/bin"; cat > "$W/bin/gh" <<EOF
#!/bin/sh
echo "\$*" >> "$W/gh.log"
case "\$*" in
  *authorAssociation*)
    if [ -f "$W/comments.json" ]; then
      while [ \$# -gt 0 ]; do [ "\$1" = --jq ] && { jq -r "\$2" "$W/comments.json"; exit; }; shift; done
    else cat "$W/comments.tsv" 2>/dev/null; fi ;;
esac
EOF
chmod +x "$W/bin/gh"; export PATH="$W/bin:$PATH"
cmd() { COMMENT_BODY="$1" COMMENTER="$2" ASSOCIATION="${3:-MEMBER}" $B $R-base/.oomm/ci/oomm-pr-command.sh 2>&1; }
t "outsider refused" 1 "$(cmd '/oomm approve spec' rando NONE | grep -c 'only collaborators')"
t "dev can't approve spec" 1 "$(cmd '/oomm approve spec' devone | grep -c "can't approve")"
out=$(cmd "$(printf '/oomm approve spec\nLooks right to me; ship the CSV first.')" pato)
t "PO approves from PR" 1 "$(echo "$out" | grep -c 'Oomm ✅')"
t "approval by roster name" 1 "$(grep -c '^spec_approved_by: Pat Owner <po@x.io> via pull request 7' docs/work/F-1/work.md)"
t "check re-run after the bot's push (finding 6)" 1 "$(grep -c 'workflow run oomm.yml --repo x/y --ref feature/f1 -f pr_number=7' "$W/gh.log")"
t "words recorded" 1 "$(grep -c 'ship the CSV first' docs/work/F-1/log.md)"
t "bot committed" 1 "$(git log -1 --format=%s | grep -c 'approve spec for F-1')"
t "pushed" "$(git rev-parse HEAD)" "$(git rev-parse origin/feature/f1 2>/dev/null || git ls-remote origin feature/f1 | cut -f1)"
t "injection-ish text rejected" 1 "$(cmd '/oomm approve $(touch $W/pwned)' lee | grep -c "didn't understand")"
t "no pwned file" 1 "$( [ -e $W/pwned ] && echo 0 || echo 1)"
t "unknown github user" 1 "$(cmd '/oomm approve plan' stranger | grep -c "isn't in the team roster")"
t "status works" 1 "$(cmd '/oomm status' stranger COLLABORATOR | grep -c 'F-1: Export')"
# roster on the PR branch can't be used to self-approve
jq '.team.members[0].roles=["tech-lead"]' .oomm/config.json > c && mv c .oomm/config.json; git commit -qam "sneaky"
touch docs/work/F-1/plan.md
t "PR-branch roster ignored" 1 "$(cmd '/oomm approve plan' devone | grep -c "can't approve")"
# generated AI tool files: a hand edit fails the check, the synced state passes it
git checkout -q .oomm/config.json 2>/dev/null; git reset -q --hard
t "pr-status: tool files ok" 0 "$(PR_AUTHOR=devone $B $R-base/.oomm/ci/oomm-pr-status.sh | grep -c 'AI tool files are out of date')"
echo "# tweak" >> .claude/skills/oomm-qa/SKILL.md; git commit -qam "hand edit"
st=$(PR_AUTHOR=devone $B $R-base/.oomm/ci/oomm-pr-status.sh)
t "pr-status: hand-edited tool file flagged" 1 "$(echo "$st" | grep -c 'AI tool files are out of date')"
t "pr-status: names the file" 1 "$(echo "$st" | grep -c 'oomm-qa/SKILL.md')"
git revert --no-edit HEAD >/dev/null
# a pull request that enables a tool (its own config) isn't judged by the default branch's tool list
OOMM_ROOT="$R" bash .oomm/oomm.sh tools disable kiro >/dev/null; git add -A; git commit -qm "drop kiro"
t "pr-status: PR's own tool list used" 0 "$(PR_AUTHOR=devone $B $R-base/.oomm/ci/oomm-pr-status.sh | grep -c 'AI tool files are out of date')"
# review finding 6: the workflow accepts the re-run and lets the bot start it
WFY="$TEMPLATE/.github/workflows/oomm.yml"
t "workflow: pr_number input" 1 "$(grep -c '^      pr_number:' "$WFY")"
t "workflow: pr-status runs on dispatch" 1 "$(grep -c "github.event_name == 'workflow_dispatch' && inputs.pr_number != ''" "$WFY")"
t "workflow: bot may start workflows" 1 "$(grep -c 'actions: write' "$WFY")"
t "workflow: dashboard job" 1 "$(grep -c '^  dashboard:$' "$WFY")"
t "workflow: dashboard kept as a download" 1 "$(grep -c 'uses: actions/upload-artifact@v7' "$WFY")"
t "workflow: pages only when turned on" 2 "$(grep -c "outputs.pages == 'true'" "$WFY")"
t "workflow: pages off by default" false "$(jq -r '.dashboard.pages' "$TEMPLATE/.oomm/config.json")"

# review finding 4: approvals committed on the branch are checked against the default branch's roster
git config user.name "Dev One"; git config user.email dev@x.io
f=docs/work/F-1/work.md
sedi 's/^plan_approved:.*/plan_approved: true/; s/^plan_approved_by:.*/plan_approved_by: Dev One on 2026-01-01/' $f
git commit -qam "forged approval"
st=$(PR_AUTHOR=devone $B $R-base/.oomm/ci/oomm-pr-status.sh); rc=$?
t "pr-status: approval by the wrong role fails" "1 1" "$rc $(echo "$st" | grep -c "F-1, plan: .*can't approve 'plan'")"
sedi 's/^plan_approved_by:.*/plan_approved_by: Lee Lead <lead@x.io> via standup on 2026-01-01/' $f; git commit -qam "named the lead"
st=$(PR_AUTHOR=devone $B $R-base/.oomm/ci/oomm-pr-status.sh)
t "pr-status: approval by an allowed role accepted" 0 "$(echo "$st" | grep -c "Approvals that can't be accepted")"
sedi 's/^plan_approved_by:.*/plan_approved_by: Someone Else on 2026-01-01/' $f; git commit -qam "stranger"
t "pr-status: approver not in roster fails" 1 "$(PR_AUTHOR=devone $B $R-base/.oomm/ci/oomm-pr-status.sh | grep -c "F-1, plan: 'Someone Else' isn't in the team roster")"
sedi 's/^plan_approved_by:.*/plan_approved_by: Lee Lead <lead@x.io> via standup on 2026-01-01/' $f; git commit -qam "named the lead"
# four eyes: with require_distinct_approver, nobody who changed a document may approve it
cp "$R-base/.oomm/config.json" "$W/basecfg"; jq '.process.require_distinct_approver = true' "$W/basecfg" > "$R-base/.oomm/config.json"
echo "# Plan" > docs/work/F-1/plan.md; git add docs/work/F-1/plan.md; git -c user.name='Lee Lead' -c user.email=lead@x.io commit -qm "plan by the lead"
t "four eyes: the plan's author can't approve it" 1 "$(PR_AUTHOR=devone $B $R-base/.oomm/ci/oomm-pr-status.sh | grep -c "F-1, plan: Lee Lead <lead@x.io> changed plan.md, so someone else must approve")"
git commit -q --amend --reset-author --no-edit
t "four eyes: someone else's plan accepted" 0 "$(PR_AUTHOR=devone $B $R-base/.oomm/ci/oomm-pr-status.sh | grep -c "can't be accepted")"
cp "$W/basecfg" "$R-base/.oomm/config.json"
# strict mode: an approval counts only if the person named commented "/oomm approve <phase>" on the PR
cp "$R-base/.oomm/config.json" "$W/basecfg"; jq '.process.approvals_via_pr = true' "$W/basecfg" > "$R-base/.oomm/config.json"
strict() { GH_TOKEN=x PR_AUTHOR=devone $B $R-base/.oomm/ci/oomm-pr-status.sh; }
printf 'pato\t/oomm approve spec\n' > "$W/comments.tsv"
st=$(strict)
t "strict: approval without a comment rejected" 1 "$(echo "$st" | grep -c "F-1, plan: 'Lee Lead <lead@x.io>' hasn't commented")"
t "strict: approval from a comment accepted" 0 "$(echo "$st" | grep -c 'F-1, spec:')"
# the two bypasses of the old git-authorship check: an extra space, and committing as oomm[bot]
sedi 's/^plan_approved:.*/plan_approved:  true/' $f; git -c user.name='oomm[bot]' commit -qam "spoofed bot"
t "strict: spoofed bot commit + extra space rejected" 1 "$(strict | grep -c "F-1, plan: 'Lee Lead <lead@x.io>' hasn't commented")"
printf 'devone\t/oomm approve plan\nlee\t/oomm approve plan F-2\n' >> "$W/comments.tsv"
t "strict: someone else's comment, or another item's, doesn't count" 1 "$(strict | grep -c "F-1, plan: 'Lee Lead <lead@x.io>' hasn't commented")"
printf 'lee\t/oomm approve plan F-1\n' >> "$W/comments.tsv"
t "strict: the approver's own comment accepted" 0 "$(strict | grep -c "can't be accepted")"
# a comment someone else edited isn't its author's words: an owner could turn any comment into an approval
c() { jq -n --arg a "$1" --arg as "$2" --arg e "$3" --arg b "$4" '{author: {login: $a}, authorAssociation: $as, editor: (if $e == "" then null else {login: $e} end), body: $b}'; }
cjson() { jq -s '{data: {repository: {pullRequest: {comments: {pageInfo: {hasNextPage: false}, nodes: .}}}}}' > "$W/comments.json"; }
{ c pato MEMBER "" '/oomm approve spec'; c lee MEMBER boss '/oomm approve plan F-1'; } | cjson
t "edited: a comment someone else edited doesn't count" 1 "$(strict | grep -c "F-1, plan: 'Lee Lead <lead@x.io>' hasn't commented")"
{ c pato MEMBER "" '/oomm approve spec'; c lee MEMBER lee "$(printf '/oomm approve plan F-1\r\nfixed a typo')"; } | cjson
t "edited: the author's own edit counts" 0 "$(strict | grep -c "can't be accepted")"
{ c pato MEMBER "" '/oomm approve spec'; c lee NONE "" '/oomm approve plan F-1'; } | cjson
t "edited: comments from outside the repository don't count" 1 "$(strict | grep -c "F-1, plan: 'Lee Lead <lead@x.io>' hasn't commented")"
{ c pato MEMBER "" '/oomm approve spec'; jq -n '{author: null, authorAssociation: "MEMBER", editor: null, body: "/oomm approve plan F-1"}'; } | cjson
t "edited: a deleted account's comment doesn't count" 1 "$(strict | grep -c "F-1, plan: 'Lee Lead <lead@x.io>' hasn't commented")"
rm -f "$W/comments.json"
t "edited: the check asks GitHub who edited each comment" 1 "$(grep -c 'editor { login }' "$W/gh.log" | awk '{print ($1 > 0)}')"
t "strict: local approve refused" 1 "$(CI='' $B .oomm/oomm.sh approve F-1 impl-plan --quote ok 2>&1 | grep -c 'only from pull request comments')"
cp "$W/basecfg" "$R-base/.oomm/config.json"
# a large trivial change is probably the wrong tier: a warning, not a failure
git switch -q main; git switch -qc chore/t1
$B .oomm/oomm.sh new T-1 trivial "Button copy" >/dev/null
seq 1 60 > src/b.js; touch docs/work/T-1/release.md
t "approve release: refused while code is uncommitted" 1 "$($B .oomm/oomm.sh approve T-1 release --by "Lee Lead <lead@x.io>" --via standup --quote "ship it" 2>&1 | grep -c 'commit the code first.*Uncommitted: src/b.js')"
t "approve release: nothing recorded" 1 "$(grep -c '^release_approved: false' docs/work/T-1/work.md)"
git add -A; git commit -qm big
echo note >"docs/work/T-1/notes-é.md"   # non-ASCII names are not quoted (core.quotePath)
$B .oomm/oomm.sh approve T-1 release --by "Lee Lead <lead@x.io>" --via standup --quote "ship it" >/dev/null
t "approve release: allowed with only docs uncommitted" 1 "$(grep -c '^release_approved: true' docs/work/T-1/work.md)"
git add -A; git commit -qm "t1 approved"
st=$(HEAD_REF=chore/t1 PR_AUTHOR=devone $B $R-base/.oomm/ci/oomm-pr-status.sh)
t "trivial: a large change is warned about" 1 "$(echo "$st" | grep -c 'A trivial item that changes 60 lines of code')"
t "trivial: the warning doesn't fail the check" 0 "$(echo "$st" | grep -c '❌')"
seq 1 5 > src/b.js; git commit -qam small
t "trivial: a small change isn't" 0 "$(HEAD_REF=chore/t1 PR_AUTHOR=devone $B $R-base/.oomm/ci/oomm-pr-status.sh | grep -c 'A trivial item')"
touch docs/work/T-1/review.md; sedi 's/^phase: [a-z]*/phase: done/' docs/work/T-1/work.md; git add -A; git commit -qm "t1 closed" --no-verify
jq '.process.gates -= ["release"]' "$R-base/.oomm/config.json" >"$W/norel.json"
st=$(HEAD_REF=chore/t1 PR_AUTHOR=devone OOMM_CONFIG="$W/norel.json" $B $R-base/.oomm/ci/oomm-pr-status.sh); rc=$?
t "done item without a release gate: unchanged since it closed, merges" "0 0" "$rc $(echo "$st" | grep -c '❌')"
seq 1 7 > src/b.js; git commit -qam "after done" --no-verify
t "done item without a release gate: code changed after it closed fails" 1 "$(HEAD_REF=chore/t1 PR_AUTHOR=devone OOMM_CONFIG="$W/norel.json" $B $R-base/.oomm/ci/oomm-pr-status.sh | grep -c 'T-1: src/b.js changed after it moved to done')"
echo 8 >>src/b.js; git add src/b.js; out=$(OOMM_CONFIG="$W/norel.json" $B .oomm/githooks/pre-commit 2>&1); rc=$?
t "pre-commit: a done item says it's done, not 'no work item'" "1 1 0" "$rc $(echo "$out" | grep -c 'T-1 is done. To change its code, reopen it') $(echo "$out" | grep -c 'No active work item')"
git checkout -q HEAD -- src/b.js
git reset -q --hard HEAD~2
# A trivial item limited to test paths, without a release gate, closed: held to its paths
jq '.process.tiers.trivial = ["implement", "review"] | .process.path_rules.trivial = "^tests/"' "$W/norel.json" >"$W/normtest.json"
t "done item without a release gate keeps its path rule" 1 "$(HEAD_REF=chore/t1 PR_AUTHOR=devone OOMM_CONFIG="$W/normtest.json" $B $R-base/.oomm/ci/oomm-pr-status.sh | grep -c 'T-1 is a trivial item: it may only change files matching')"
# Closing an item needs the code committed
git switch -q main; git switch -qc chore/t2
OOMM_CONFIG="$W/normtest.json" $B .oomm/oomm.sh new T-2 trivial "Close" >/dev/null; mkdir -p tests; echo x >tests/x.sh
touch docs/work/T-2/review.md; OOMM_CONFIG="$W/normtest.json" $B .oomm/oomm.sh advance T-2 >/dev/null 2>&1
t "advance to done: refused while code is uncommitted" "1 review" "$(OOMM_CONFIG="$W/normtest.json" $B .oomm/oomm.sh advance T-2 2>&1 | grep -c "T-2: commit the code first.*closing the item.*tests/x.sh") $(sed -n 's/^phase: \([a-z-]*\).*/\1/p' docs/work/T-2/work.md)"
git add -A; git commit -qm t2 --no-verify
t "advance to done: allowed once committed" 1 "$(OOMM_CONFIG="$W/normtest.json" $B .oomm/oomm.sh advance T-2 2>&1 | grep -c 'T-2 is done')"
git add -A; git commit -qm "t2 closed" --no-verify; git switch -q chore/t1

# The release approval is the approval to merge: code can't merge before it, or change after it.
git switch -q main; git switch -qc feature/g1
gstatus() { HEAD_REF=feature/g1 PR_AUTHOR=devone $B $R-base/.oomm/ci/oomm-pr-status.sh; }
$B .oomm/oomm.sh new G-1 feature "Gate" >/dev/null
for d in requirement spec plan implementation-plan; do touch docs/work/G-1/$d.md; done
$B .oomm/oomm.sh advance G-1 >/dev/null
$B .oomm/oomm.sh approve G-1 spec --by "Pat Owner <po@x.io>" --via standup --quote ok >/dev/null
$B .oomm/oomm.sh approve G-1 plan --by "Lee Lead <lead@x.io>" --via standup --quote ok >/dev/null
$B .oomm/oomm.sh approve G-1 impl-plan --quote ok >/dev/null
sedi 's/<fill in before stopping>/next/' docs/work/G-1/work.md; echo g > src/g.js; git add -A; git commit -qm implement
st=$(gstatus); rc=$?
t "release gate: code at implement can't merge" "1 1" "$rc $(echo "$st" | grep -c "G-1 is at 'implement': its release isn't approved yet")"
for d in review security qa release; do touch docs/work/G-1/$d.md; done
$B .oomm/oomm.sh advance G-1 --to release >/dev/null 2>&1
$B .oomm/oomm.sh approve G-1 release --by "Lee Lead <lead@x.io>" --via standup --quote "ship it" >/dev/null
sedi 's/<fill in before stopping>/next/' docs/work/G-1/work.md; git add -A; git commit -qm "release approved"
echo g2 > src/g.js; git commit -qam "late change" --no-verify
t "release gate: code changed after the approval can't merge (at release)" 1 "$(gstatus | grep -c 'G-1: code changed after its release was approved (src/g.js)')"
git reset -q --hard HEAD~1
st=$(gstatus); rc=$?
t "release gate: approved and unchanged merges" "0 0" "$rc $(echo "$st" | grep -c 'Not approved for release')"
# Closed before merging (retro done): the release approval still covers the code.
for d in deploy monitor retro; do touch docs/work/G-1/$d.md; done; sedi 's/^phase: [a-z-]*/phase: done/' docs/work/G-1/work.md; git add -A; git commit -qm closed --no-verify
st=$(gstatus); rc=$?
t "release gate: a done item with an approved release merges" "0 0" "$rc $(echo "$st" | grep -c 'Code changed without')"
jq '.process.path_rules.feature = "^lib/"' "$R-base/.oomm/config.json" >"$W/pathrule.json"
t "release gate: a done item keeps its tier's path rule" 1 "$(OOMM_CONFIG="$W/pathrule.json" gstatus | grep -c "G-1 is a feature item: it may only change files matching \`^lib/\` (src/g.js)")"
jq '.process.path_rules.feature = "^src/"' "$R-base/.oomm/config.json" >"$W/pathok.json"
t "done item inside its tier's paths merges" 0 "$(OOMM_CONFIG="$W/pathok.json" gstatus | grep -c '❌')"
echo g3 >src/g.js; git add src/g.js; out=$($B .oomm/githooks/pre-commit 2>&1); rc=$?
t "pre-commit: a done item with an approved release says frozen" "1 1" "$rc $(echo "$out" | grep -c 'G-1 is done and its release was approved, so the code is frozen')"
git checkout -q HEAD -- src/g.js
$B .oomm/oomm.sh new G-2 feature "Still open" >/dev/null
t "release gate: a done item beside an active one: the active one is checked" 1 "$(gstatus | grep -c 'Code changed without')"
rm -rf docs/work/G-2
echo g2 > src/g.js; git commit -qam "late change" --no-verify
t "release gate: code changed after the approval can't merge" 1 "$(gstatus | grep -c 'G-1: code changed after its release was approved (src/g.js)')"
git reset -q --hard HEAD~2
git switch -q main; echo m > src/m.js; git add -A; git commit -qm "main moves on"; git push -q origin main; git fetch -q origin
git switch -q feature/g1; git merge -q --no-edit main
t "release gate: merging the default branch in isn't a change" 0 "$(gstatus | grep -c 'Not approved for release')"
t "release gate: off when release isn't a gate" 0 "$(jq '.process.gates -= ["release"]' "$R-base/.oomm/config.json" > "$W/nogate.json"; git reset -q --hard HEAD~1; echo g3 > src/g.js; git commit -qam late --no-verify; OOMM_CONFIG="$W/nogate.json" gstatus | grep -c 'Not approved for release')"

# The tier: changing it must not skip approvals. It changes only through oomm.sh retier, and dropping gates
# needs someone who may approve them (with approvals_via_pr, from a /oomm retier comment).
git switch -q main; git switch -qc feature/r1; Q=--quote
tierof() { awk '/^tier:/{print $2; exit}' docs/work/$1/work.md; }
phaseof() { awk '/^phase:/{print $2; exit}' docs/work/$1/work.md; }
gedit() { jq -n --arg f "$R/$1" --arg o "$2" --arg n "$3" '{tool_input:{file_path:$f, old_string:$o, new_string:$n}}' | $B .oomm/hooks/guard-edit.sh >/dev/null 2>&1; echo $?; }
gcode() { echo "{\"tool_input\":{\"file_path\":\"$R/$1\"}}" | $B .oomm/hooks/guard-edit.sh >/dev/null 2>&1; echo $?; }
rstatus() { HEAD_REF=feature/r1 PR_AUTHOR=devone $B $R-base/.oomm/ci/oomm-pr-status.sh; }
$B .oomm/oomm.sh new R-1 feature "Retier me" >/dev/null; sedi 's/<fill in before stopping>/next/' docs/work/R-1/work.md
git add -A; git commit -qm r1
t "retier: the tier can't be edited by hand" 2 "$(gedit docs/work/R-1/work.md 'tier: feature' 'tier: trivial')"
t "retier: other work.md edits still allowed" 0 "$(gedit docs/work/R-1/work.md 'title: Retier me' 'title: Retier me now')"
$B .oomm/oomm.sh new R-2 trivial "Sneak in" >/dev/null
t "retier: a lighter second item doesn't open code the first still gates" 2 "$(gcode src/r.js)"
rm -rf docs/work/R-2
t "retier: a developer can't drop the spec gate" 1 "$($B .oomm/oomm.sh retier R-1 trivial --quote small 2>&1 | grep -c "can't approve 'spec'")"
t "retier: needs words" 1 "$($B .oomm/oomm.sh retier R-1 trivial --by 'Pat Owner <po@x.io>' 2>&1 | grep -c 'needs the words')"
sedi 's/^tier: feature/tier: trivial/' docs/work/R-1/work.md; git add -A
t "retier: pre-commit refuses a hand edit" 1 "$($B .oomm/githooks/pre-commit 2>&1 | grep -c 'tier changed from feature to trivial by hand')"
git commit -qm "hand retier" --no-verify
$B .oomm/oomm.sh reset R-1 implement x >/dev/null; sedi 's/<fill in before stopping>/next/' docs/work/R-1/work.md
echo r > src/r.js; git add -A; git commit -qm code --no-verify
st=$(rstatus); rc=$?
t "retier: the PR check catches a hand edit" "1 1" "$rc $(echo "$st" | grep -c 'R-1: changed from feature to trivial, skipping the spec plan impl-plan approvals')"
git reset -q --hard HEAD~2
out=$($B .oomm/oomm.sh retier R-1 trivial --by "Pat Owner <po@x.io>" --via standup $Q "it's a one-liner" 2>&1)
t "retier: an approver may agree" "trivial implement" "$(tierof R-1) $(phaseof R-1)"
t "retier: recorded who and their words" "1 1" "$(grep -c '^retiered_by: Pat Owner <po@x.io> via standup on .*, from feature' docs/work/R-1/work.md) $(grep -c "Retiered from feature to trivial by Pat Owner.*one-liner" docs/work/R-1/log.md)"
sedi 's/<fill in before stopping>/next/' docs/work/R-1/work.md; echo r > src/r.js; git add -A
t "retier: pre-commit accepts oomm.sh retier" 0 "$($B .oomm/githooks/pre-commit 2>&1 | grep -c 'tier changed')"
git commit -qm "agreed retier" --no-verify
t "retier: the PR check accepts an agreed retier" 0 "$(rstatus | grep -c "can't be accepted")"
cp "$R-base/.oomm/config.json" "$W/basecfg"; jq '.process.approvals_via_pr = true' "$W/basecfg" > "$R-base/.oomm/config.json"
: > "$W/comments.tsv"
t "strict: a retier needs the approver's comment" 1 "$(GH_TOKEN=x rstatus | grep -c "R-1: 'Pat Owner <po@x.io>' hasn't commented \`/oomm retier trivial\`")"
printf 'pato\t/oomm retier trivial R-1\n' > "$W/comments.tsv"
t "strict: the approver's /oomm retier comment accepted" 0 "$(GH_TOKEN=x rstatus | grep -c "can't be accepted")"
t "strict: a retier to a heavier tier is local" 0 "$(CI='' $B .oomm/oomm.sh retier R-1 feature $Q "bigger than we thought" >/dev/null 2>&1; echo $?)"
t "strict: dropping gates locally refused" 1 "$(CI='' $B .oomm/oomm.sh retier R-1 bug --by 'Pat Owner <po@x.io>' $Q ok 2>&1 | grep -c "comments '/oomm retier bug'")"
cp "$W/basecfg" "$R-base/.oomm/config.json"; git reset -q --hard
out=$(HEAD_REF=feature/r1 cmd '/oomm retier feature R-1' pato)
t "PR comment: /oomm retier" "1 feature" "$(echo "$out" | grep -c 'Oomm ✅') $(tierof R-1)"

# With approvals_via_pr an expedite (anyone at a keyboard can start one) merges only once an approver confirmed
# it with a /oomm confirm-expedite comment.
git switch -q main; git switch -qc hotfix/x1
xstatus() { HEAD_REF=hotfix/x1 PR_AUTHOR=devone $B $R-base/.oomm/ci/oomm-pr-status.sh; }
$B .oomm/oomm.sh new X-1 hotfix "Outage" >/dev/null
$B .oomm/oomm.sh expedite X-1 "outage" $Q "go" >/dev/null
touch docs/work/X-1/requirement.md docs/work/X-1/plan.md; $B .oomm/oomm.sh advance X-1 --to implement >/dev/null 2>&1
sedi 's/<fill in before stopping>/next/' docs/work/X-1/work.md; echo x > src/x.js; git add -A; git commit -qm fix
t "expedite: unconfirmed merges without approvals_via_pr" 0 "$(xstatus | grep -c "can't be accepted")"
jq '.process.approvals_via_pr = true' "$W/basecfg" > "$R-base/.oomm/config.json"; : > "$W/comments.tsv"
st=$(GH_TOKEN=x xstatus); rc=$?
t "strict: an unconfirmed expedite can't merge" "1 1" "$rc $(echo "$st" | grep -c 'X-1 was expedited: before it merges')"
$B .oomm/oomm.sh confirm-expedite X-1 --by "Lee Lead <lead@x.io>" --via call $Q "agreed" >/dev/null; git commit -qam confirm
t "strict: a confirmation needs the approver's comment" 1 "$(GH_TOKEN=x xstatus | grep -c "X-1: 'Lee Lead <lead@x.io>' hasn't commented \`/oomm confirm-expedite\`")"
printf 'lee\t/oomm confirm-expedite\n' > "$W/comments.tsv"
t "strict: a confirmed expedite merges" 0 "$(GH_TOKEN=x xstatus | grep -c "can't be accepted")"
cp "$W/basecfg" "$R-base/.oomm/config.json"

# --by: an approval recorded for someone else must say where they gave it, and the pull request check compares
# the person named with whoever committed the record (approvals_via_pr is off here).
git switch -q main; git switch -qc feature/v1; git config user.name "Dev One"; git config user.email dev@x.io
$B .oomm/oomm.sh new V-1 feature "Relay" >/dev/null; touch docs/work/V-1/requirement.md docs/work/V-1/spec.md
$B .oomm/oomm.sh advance V-1 >/dev/null; sedi 's/<fill in before stopping>/next/' docs/work/V-1/work.md; git add -A; git commit -qm v1
VB=$(git rev-parse HEAD)
vstatus() { HEAD_REF=feature/v1 PR_AUTHOR=devone $B $R-base/.oomm/ci/oomm-pr-status.sh; }
vrec() {   # BY-FIELD [NAME EMAIL]: a spec approval written into work.md and committed as NAME <EMAIL>
  git reset -q --hard "$VB"
  sedi "s/^spec_approved:.*/spec_approved: true/; s/^spec_approved_by:.*/spec_approved_by: $1 on 2026-01-01/" docs/work/V-1/work.md
  git -c user.name="${2:-Dev One}" -c user.email="${3:-dev@x.io}" commit -qam "approval"
}
t "--by: someone else's approval needs --via" 1 "$($B .oomm/oomm.sh approve V-1 spec --by 'Pat Owner <po@x.io>' $Q ok 2>&1 | grep -c "isn't you (Dev One <dev@x.io>): say where they approved with --via")"
$B .oomm/oomm.sh approve V-1 spec --by "Pat Owner <po@x.io>" --via "standup" $Q "spec is right" >/dev/null; git commit -qam relayed
st=$(vstatus)
t "--by: a relayed approval passes" 0 "$(echo "$st" | grep -c "can't be accepted")"
t "--by: and is listed for reviewers" 1 "$(echo "$st" | grep -c '| V-1, spec | Pat Owner <po@x.io> | Dev One | standup |')"
vrec "Pat Owner <po@x.io>"
t "--by: someone else's name, no --via, refused" 1 "$(vstatus | grep -c "V-1, spec: names 'Pat Owner <po@x.io>' as the approver, but Dev One <dev@x.io> recorded it without saying where")"
vrec "Pat Owner <po@x.io>" "Pat Owner" "pat@elsewhere.io"
st=$(vstatus)
t "--by: committed by the approver themselves (name match)" "0 0" "$(echo "$st" | grep -c "can't be accepted") $(echo "$st" | grep -c 'recorded by someone else')"
vrec "Pat Owner <po@x.io> via pull request 7"
t "--by: 'via pull request' isn't checked without access to its comments" 0 "$(vstatus | grep -c "can't be accepted")"
: > "$W/comments.tsv"
t "--by: a claimed /oomm comment that isn't there is refused" 1 "$(GH_TOKEN=x vstatus | grep -c "V-1, spec: recorded as given by 'Pat Owner <po@x.io>' on this pull request, but they haven't commented")"
printf 'pato\t/oomm approve spec\n' > "$W/comments.tsv"
st=$(GH_TOKEN=x vstatus)
t "--by: the /oomm comment is there" "0 0" "$(echo "$st" | grep -c "can't be accepted") $(echo "$st" | grep -c 'recorded by someone else')"
# process.require_signed_approvals: a new approval counts only from a commit the approver signed, or their comment
jq '.process.require_signed_approvals = true' "$R-base/.oomm/config.json" > c && mv c "$R-base/.oomm/config.json"
rm -f "$W/comments.tsv"
vrec "Pat Owner <po@x.io>" "Pat Owner" "po@x.io"
t "signed: unchecked without GitHub or allowed_signers is refused" 1 "$(vstatus | grep -c "V-1, spec: signatures can't be checked here")"
for k in pat lee; do ssh-keygen -q -t ed25519 -N '' -C "$k" -f "$W/$k"; done
git switch -q main
printf 'po@x.io namespaces="git" %s\nlead@x.io namespaces="git" %s\n' "$(cut -d' ' -f1,2 "$W/pat.pub")" "$(cut -d' ' -f1,2 "$W/lee.pub")" > .oomm/allowed_signers
git add .oomm/allowed_signers; git commit -qm "approvers' keys"; git push -q origin main; git switch -q feature/v1
vsign() {   # KEY: the spec approval, committed as Pat Owner and signed with KEY
  vrec "Pat Owner <po@x.io>" "Pat Owner" "po@x.io"
  git -c gpg.format=ssh -c user.signingkey="$W/$1" commit -q --amend --no-edit -S
}
vsign pat
t "signed: by the approver's own key, accepted" 0 "$(vstatus | grep -c "can't be accepted")"
vsign lee
t "signed: with someone else's key, refused" 1 "$(vstatus | grep -c "V-1, spec: commit .* isn't signed by Pat Owner <po@x.io>")"
vrec "Pat Owner <po@x.io>" "Pat Owner" "po@x.io"
t "signed: unsigned, refused" 1 "$(vstatus | grep -c "V-1, spec: commit .* isn't signed by Pat Owner")"
git reset -q --hard "$VB"
$B .oomm/oomm.sh approve V-1 spec --by "Pat Owner <po@x.io>" --via "standup" $Q "spec is right" >/dev/null; git commit -qam relayed
t "signed: a relayed approval needs the approver's comment" 1 "$(vstatus | grep -c "comments \`/oomm approve spec\` on this pull request")"
printf 'pato\t/oomm approve spec\n' > "$W/comments.tsv"
t "signed: with their /oomm comment, accepted" 0 "$(GH_TOKEN=x vstatus | grep -c "can't be accepted")"
rm -f "$W/comments.tsv"
# On GitHub (no allowed_signers): GitHub's verification of the commit, and the committer's account
git switch -q main; git rm -q .oomm/allowed_signers; git commit -qm "no keys file"; git push -q origin main; git switch -q feature/v1
cat >> "$W/bin/gh" <<EOF2
case "\$*" in *repos/x/y/commits/*) cat "$W/verify.tsv" ;; esac
EOF2
vrec "Pat Owner <po@x.io>" "Pat Owner" "po@x.io"
printf 'true\tpato\n' > "$W/verify.tsv"
t "signed (GitHub): verified, by the approver's account" 0 "$(GH_TOKEN=x vstatus | grep -c "can't be accepted")"
printf 'false\tpato\n' > "$W/verify.tsv"
t "signed (GitHub): not verified, refused" 1 "$(GH_TOKEN=x vstatus | grep -c "isn't signed by Pat Owner")"
printf 'true\tlee\n' > "$W/verify.tsv"
t "signed (GitHub): verified for another account, refused" 1 "$(GH_TOKEN=x vstatus | grep -c "isn't signed by Pat Owner")"
jq '.process.require_signed_approvals = false' "$R-base/.oomm/config.json" > c && mv c "$R-base/.oomm/config.json"
finish ci
