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
mkdir -p "$W/bin"; printf '#!/bin/sh\necho "$*" >> "%s/gh.log"\ncase "$*" in *author_association*) cat "%s/comments.tsv" 2>/dev/null ;; esac\n' "$W" "$W" > "$W/bin/gh"; chmod +x "$W/bin/gh"; export PATH="$W/bin:$PATH"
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
t "strict: local approve refused" 1 "$(CI='' $B .oomm/oomm.sh approve F-1 impl-plan --quote ok 2>&1 | grep -c 'only from pull request comments')"
cp "$W/basecfg" "$R-base/.oomm/config.json"
# a large trivial change is probably the wrong tier: a warning, not a failure
git switch -q main; git switch -qc chore/t1
$B .oomm/oomm.sh new T-1 trivial "Button copy" >/dev/null
seq 1 60 > src/b.js; git add -A; git commit -qm big
st=$(HEAD_REF=chore/t1 PR_AUTHOR=devone $B $R-base/.oomm/ci/oomm-pr-status.sh)
t "trivial: a large change is warned about" 1 "$(echo "$st" | grep -c 'A trivial item that changes 60 lines of code')"
t "trivial: the warning doesn't fail the check" 0 "$(echo "$st" | grep -c '❌')"
seq 1 5 > src/b.js; git commit -qam small
t "trivial: a small change isn't" 0 "$(HEAD_REF=chore/t1 PR_AUTHOR=devone $B $R-base/.oomm/ci/oomm-pr-status.sh | grep -c 'A trivial item')"
finish ci
