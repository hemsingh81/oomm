#!/usr/bin/env bash
# Delivery metrics (oomm.sh metrics), the approvals audit (oomm.sh audit) and Slack / Teams messages
# (oomm.sh notify), from work items with a known history. Usage: bash tests/reports.sh
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"
R=$W/r
new_repo "$R"
cd "$R" || exit 1
jq '.team.mode = "team" | .team.members = [
      {"name": "Po One", "email": "po@x.io", "roles": ["product-owner"], "slack": "U1"},
      {"name": "Lead Two", "email": "lead@x.io", "roles": ["tech-lead", "developer"], "slack": "U2"},
      {"name": "Dev One", "email": "dev@x.io", "roles": ["developer", "qa", "business-analyst", "devops"]}]' \
  .oomm/config.json >c.json && mv c.json .oomm/config.json

item() {   # ID TIER PHASE CREATED WAITING TITLE, then the log rows on standard input
  mkdir -p "docs/work/$1"
  sed -e "s/^id: .*/id: $1/" -e "s/^tier: [a-z]*/tier: $2/" -e "s/^phase: [a-z-]*/phase: $3/" -e "s/^created: [0-9-]*/created: $4/" \
      -e "s/^waiting_on: [^#]*/waiting_on: $5   /" -e "s/^title: .*/title: $6/" -e "s/^branch: .*/branch: main/" \
      docs/work/_templates/work.md >"docs/work/$1/work.md"
  { printf '| Date | Phase | Note | Who |\n|------|-------|------|-----|\n'; cat; } >"docs/work/$1/log.md"
}
item A-1 feature done 2026-01-01 "" Alpha <<'EOF'
| 2026-01-01 | requirement | Work item created (feature). | Dev One <dev@x.io> |
| 2026-01-02 | requirement | Request written. Next: spec. | Dev One <dev@x.io> |
| 2026-01-03 | spec | Waiting on: product-owner: approve spec | Dev One <dev@x.io> |
| 2026-01-06 | spec | Approved by Po One <po@x.io> via Slack: "Looks good". Next: plan. | Dev One <dev@x.io> |
| 2026-01-08 | spec | Reopened at 'spec': scope changed. Approvals from here on were cleared. | Dev One <dev@x.io> |
| 2026-01-09 | spec | Approved by Po One <po@x.io>: "OK now". Next: plan. | Po One <po@x.io> |
| 2026-01-10 | plan | Shipped as a demo. Next: done. | Dev One <dev@x.io> |
EOF
item B-1 bug plan 2026-01-05 "tech-lead: approve plan" Beta <<'EOF'
| 2026-01-05 | requirement | Work item created (feature). | Dev One <dev@x.io> |
| 2026-01-05 | requirement | Retiered from feature to bug by Lead Two <lead@x.io> via call: "it is a bug". Every approval was cleared. | Dev One <dev@x.io> |
| 2026-01-05 | requirement | Bug reproduced. Next: plan. | Dev One <dev@x.io> |
| 2026-01-06 | plan | Waiting on: tech-lead: approve plan | Dev One <dev@x.io> |
EOF
git add -A && git commit -qm "two items"

# Metrics
m=$($B .oomm/oomm.sh metrics --since 2026-01-01 --json)
t "metrics: active items" 2 "$(jq .items_active <<<"$m")"
t "metrics: finished" 1 "$(jq .items_finished <<<"$m")"
t "metrics: cycle time" "feature 1 216" "$(jq -r '.cycle_time[] | "\(.tier) \(.count) \(.median)"' <<<"$m")"
t "metrics: approval wait (asked, then re-entered after reopen)" "spec 2 48 72" "$(jq -r '.approval_wait[] | "\(.stage) \(.count) \(.median) \(.longest)"' <<<"$m")"
t "metrics: waiting now" "B-1 plan" "$(jq -r '.waiting_now[] | "\(.id) \(.stage)"' <<<"$m")"
t "metrics: requirement stage time (a retier starts it again)" "3 0" "$(jq -r '.stage_time[] | select(.stage == "requirement") | "\(.count) \(.median)"' <<<"$m")"
t "metrics: reopened" "1 50 A-1" "$(jq -r '"\(.reopened.count) \(.reopen_rate) \(.reopened.items | join(","))"' <<<"$m")"
t "metrics: retiered" 1 "$(jq .retiered <<<"$m")"
md=$($B .oomm/oomm.sh metrics --since 2026-01-01)
t "metrics: markdown cycle row" 1 "$(grep -c '^| feature | 1 | 9 d | 9 d | 9 d |$' <<<"$md")"
t "metrics: markdown reopen line" 1 "$(grep -c '^- Reopened: 1 of 2 item(s) (50%): A-1; at spec 1$' <<<"$md")"
t "metrics: period filter" 0 "$($B .oomm/oomm.sh metrics --since 2026-02-01 --json | jq .items_finished)"
t "metrics: bad date refused" 1 "$($B .oomm/oomm.sh metrics --since yesterday >/dev/null 2>&1; echo $?)"

# Audit
a=$($B .oomm/oomm.sh audit --json)
t "audit: events" "approved,approved,kind of work changed (approvals cleared),reopened (later approvals cleared)" \
  "$(jq -r 'map(.event) | sort | join(",")' <<<"$a")"
t "audit: relayed approval" "Po One <po@x.io>|Slack|Looks good|Dev One <dev@x.io>" \
  "$(jq -r '.[] | select(.words == "Looks good") | "\(.approver)|\(.given_via)|\(.words)|\(.recorded_by)"' <<<"$a")"
t "audit: own approval" themselves "$(jq -r '.[] | select(.words == "OK now") | .given_via' <<<"$a")"
t "audit: kind change" "Lead Two <lead@x.io>|call" "$(jq -r '.[] | select(.event | startswith("kind")) | "\(.approver)|\(.given_via)"' <<<"$a")"
t "audit: one item" 1 "$($B .oomm/oomm.sh audit b-1 --json | jq length)"
t "audit: until" 1 "$($B .oomm/oomm.sh audit --until 2026-01-05 --json | jq length)"
csv=$($B .oomm/oomm.sh audit --csv)
t "audit: csv header" '"date","id","title","kind","stage","event","approver","given_via","words","recorded_by"' "$(head -1 <<<"$csv")"
t "audit: csv rows" 5 "$(wc -l <<<"$csv" | tr -d ' ')"
t "audit: markdown summary" 1 "$($B .oomm/oomm.sh audit | grep -c '^4 event(s): 2 approval(s), 0 expedite event(s), 2 reopen or kind change(s).$')"

# Notify: a stand-in curl records what would be posted.
mkdir -p "$W/bin"
cat >"$W/bin/curl" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\$*" >>"$W/args"
while [ \$# -gt 0 ]; do case "\$1" in --data) printf '%s\n' "\$2" >>"$W/posted"; shift 2 ;; -K) [ "\$2" = - ] && tee -a "$W/config" | sed -n 's/^url = "\(.*\)"\$/\1/p' >>"$W/urls"; shift 2 ;; *) shift ;; esac; done
printf '%s' "\${FAKE_HTTP:-200}"
EOF
chmod +x "$W/bin/curl"
export PATH="$W/bin:$PATH"
out=$($B .oomm/oomm.sh notify digest --dry-run)
t "notify: digest lists waiting work" 1 "$(grep -c '^- B-1 Beta: ' <<<"$out")"
t "notify: digest names who" 1 "$(grep -c '(Lead Two)$' <<<"$out")"
t "notify: no webhook, nothing posted" 1 "$($B .oomm/oomm.sh notify digest | grep -c 'no webhook set')"
OOMM_SLACK_WEBHOOK=https://hooks.example/s OOMM_TEAMS_WEBHOOK=https://teams.example/t $B .oomm/oomm.sh notify item B-1 >/dev/null
t "notify: both posted" "https://hooks.example/s https://teams.example/t" "$(tr '\n' ' ' <"$W/urls" | sed 's/ $//')"
t "notify: webhook address not in curl's arguments" 0 "$(grep -c 'example/' "$W/args")"
OOMM_SLACK_WEBHOOK='https://hooks.example/a"b\c' $B .oomm/oomm.sh notify test >/dev/null
t "notify: quotes and backslashes escaped for curl" 'url = "https://hooks.example/a\"b\\c"' "$(tail -1 "$W/config")"
t "notify: slack mentions" 1 "$(head -1 "$W/posted" | jq -r .text | grep -c '<@U2>')"
t "notify: teams card" AdaptiveCard "$(sed -n 2p "$W/posted" | jq -r '.attachments[0].content.type')"
t "notify: no email in messages" 0 "$(grep -c '@x.io' "$W/posted")"
out=$(FAKE_HTTP=500 OOMM_SLACK_WEBHOOK=https://hooks.example/s $B .oomm/oomm.sh notify test 2>&1); rc=$?
t "notify: failure is a warning" 0 "$rc"
t "notify: failure says so" 1 "$(grep -c "couldn't post to slack (HTTP 500)" <<<"$out")"
# changed: an approval and a new wait since the last commit
sedi -e 's/^plan_approved: false/plan_approved: true/' -e 's/^plan_approved_by:.*/plan_approved_by: Lead Two <lead@x.io> on 2026-01-07/' \
  -e 's/^waiting_on: .*/waiting_on: qa: verify the fix/' docs/work/B-1/work.md
out=$($B .oomm/oomm.sh notify changed HEAD --dry-run)
t "notify changed: approval" 1 "$(grep -c '^- B-1 Beta: plan approved by Lead Two$' <<<"$out")"
t "notify changed: new wait" 1 "$(grep -c '^- B-1 Beta: now waiting on qa: verify the fix (Dev One)$' <<<"$out")"
t "notify changed: unchanged item quiet" 0 "$(grep -c 'A-1' <<<"$out")"
t "notify changed: unknown ref" 1 "$($B .oomm/oomm.sh notify changed nope --dry-run | grep -c "isn't in this clone")"
jq '.notify.digest = false' .oomm/config.json >c.json && mv c.json .oomm/config.json
t "notify: digest can be turned off" 1 "$($B .oomm/oomm.sh notify digest --dry-run | grep -c 'is off')"
# The GitHub workflow posts both messages, with webhook addresses only from secrets.
WF="$TEMPLATE/.github/workflows/oomm.yml"
t "workflow: daily message" 1 "$(grep -c 'bash .oomm/oomm.sh notify digest' "$WF")"
t "workflow: message on push" 1 "$(grep -c 'bash base/.oomm/oomm.sh notify changed "$ref"' "$WF")"
t "workflow: webhooks from secrets" 2 "$(grep -c 'OOMM_SLACK_WEBHOOK: ${{ secrets.OOMM_SLACK_WEBHOOK }}' "$WF")"
# Timestamps: new log rows are UTC to the minute, and metrics measure them in hours and minutes.
item C-1 feature done 2026-03-01 "" Gamma <<'EOT'
| 2026-03-01T09:00Z | requirement | Work item created (feature). | Dev One <dev@x.io> |
| 2026-03-01T09:30Z | spec | Waiting on: product-owner: approve spec | Dev One <dev@x.io> |
| 2026-03-01T10:15Z | spec | Approved by Po One <po@x.io>: "fine". Next: plan. | Po One <po@x.io> |
| 2026-03-01T15:00Z | plan | Shipped. Next: done. | Dev One <dev@x.io> |
EOT
m=$($B .oomm/oomm.sh metrics --since 2026-03-01 --json)
t "metrics: unit" hours "$(jq -r .unit <<<"$m")"
t "metrics: cycle time from timestamps" "feature 1 6" "$(jq -r '.cycle_time[] | "\(.tier) \(.count) \(.median)"' <<<"$m")"
t "metrics: approval wait in minutes" 1 "$($B .oomm/oomm.sh metrics --since 2026-03-01 | grep -c '^| spec | 1 | 45 min | 45 min | 45 min |$')"
t "audit: time shown" 1 "$($B .oomm/oomm.sh audit C-1 --md | grep -c '2026-03-01 10:15')"
t "log row: UTC timestamp" 1 "$($B .oomm/oomm.sh wait C-1 "qa: check" >/dev/null 2>&1; tail -1 docs/work/C-1/log.md | grep -cE '^\| [0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}Z \| [a-z-]+ \| Waiting on: qa: check \|')"
finish reports
