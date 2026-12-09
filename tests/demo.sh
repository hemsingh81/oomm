#!/usr/bin/env bash
# The demo builder (demo/make-demo.sh): it runs end to end, every approval passes the pull request check, and
# each branch is at the stage the demo promises. Usage: bash tests/demo.sh
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"
D=$W/demo
out=$($B "$NEWSETUP/demo/make-demo.sh" "$D" --approver demo-maintainer 2>&1); rc=$?
t "demo: builds" 0 "$rc"
[ "$rc" = 0 ] || { echo "$out"; finish demo; }
cd "$D" || exit 1
board=$($B .oomm/oomm.sh status 2>/dev/null)
t "demo: DUE-1 waits for review" 1 "$(echo "$board" | grep -c '^| DUE-1 | feature | review | tech-lead: review |')"
t "demo: BUG-2 is in QA" 1 "$(echo "$board" | grep -c '^| BUG-2 | bug | qa | qa: verify the fix |')"
t "demo: SHARE-1 waits for go / no-go" 1 "$(echo "$board" | grep -c '^| SHARE-1 | initiative | discovery ⛔ |')"
t "demo: TRIV-1 is done on main" done "$(awk '/^phase:/{print $2; exit}' docs/work/TRIV-1/work.md)"
t "demo: maintainer may approve" "product-owner tech-lead" "$(jq -r '.team.members[] | select(.github == "demo-maintainer") | .roles | join(" ")' .oomm/config.json)"
t "demo: dashboard written" 1 "$(grep -c 'id="oomm-data"' dashboard.html)"
t "demo: AGENTS.md names the project" "1 0" "$(grep -c '^# todo-api$' AGENTS.md) $(grep -c '<Project name>' AGENTS.md)"
git init -q --bare "$W/remote.git"; git remote add origin "$W/remote.git"; git push -q --all origin; git fetch -q origin
git clone -q -b main "$W/remote.git" "$W/base"
for b in feature/due-dates bug/blank-titles initiative/shared-lists; do
  git switch -q "$b"
  t "demo: $b records are consistent" 0 "$($B .oomm/oomm.sh check >/dev/null 2>&1; echo $?)"
  st=$(OOMM_ROOT=$D OOMM_CONFIG=$W/base/.oomm/config.json OOMM_BIN=$W/base/.oomm/oomm.sh CI=true BASE_REF=main HEAD_REF=$b \
       PR_AUTHOR=chen GH_TOKEN='' GITHUB_REPOSITORY=x/y PR_NUMBER=1 $B "$W/base/.oomm/ci/oomm-pr-status.sh")
  t "demo: $b approvals accepted by the check" 0 "$(echo "$st" | grep -c "can't be accepted")"
done
finish demo
