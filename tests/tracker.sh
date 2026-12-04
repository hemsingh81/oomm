#!/usr/bin/env bash
# Tracker integration (Jira, GitHub Issues, Azure Boards) against a fake curl: nothing leaves the machine.
# Usage: bash tests/tracker.sh
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"
O() { $B .oomm/oomm.sh "$@"; }
fmv() { awk -v k="$2" -F': *' '$1 == k { sub(/[ \t]+#.*$/, "", $2); print $2; exit }' "docs/work/$1/work.md"; }
setfm() { sedi "s/^$2: .*/$2: $3/" "docs/work/$1/work.md"; }   # tests only: put an item in a phase directly
b64() { printf '%s' "$1" | base64 | tr -d '\n'; }

# ---------- the fake curl
# Answers from $FAKE/routes: "METHOD<TAB>URL substring<TAB>HTTP status<TAB>JSON body", first match wins
# (default 200 {}). Logs "METHOD URL CONTENT-TYPE" to calls, request bodies to bodies, the -K config
# (where the token travels) to auth, and its argv to argv. FAKE_DOWN=1 behaves like an unreachable host.
cat >"$W/fakecurl" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$FAKE/argv"
method=GET out="" data="" url="" ctype="" cfg=""
while [ $# -gt 0 ]; do
  case "$1" in
    -K) [ "$2" = - ] && cfg=$(cat); shift 2 ;;
    -X) method=$2; shift 2 ;;
    -o) out=$2; shift 2 ;;
    -H) case "$2" in Content-Type:*) ctype=${2#Content-Type: } ;; esac; shift 2 ;;
    --data-binary) data=$(cat "${2#@}"); shift 2 ;;
    -w | --connect-timeout | --max-time) shift 2 ;;
    -*) shift ;;
    *) url=$1; shift ;;
  esac
done
printf '%s\n' "$cfg" >>"$FAKE/auth"
echo "$method $url $ctype" >>"$FAKE/calls"
[ -n "$data" ] && printf '%s\n' "$data" >>"$FAKE/bodies"
if [ "${FAKE_DOWN:-}" = 1 ]; then echo "curl: (7) Failed to connect" >&2; printf '000'; exit 7; fi
status=200 body='{}'
if [ -f "$FAKE/routes" ]; then
  while IFS=$'\t' read -r m sub st bd; do
    [ "$m" = "$method" ] || continue
    case "$url" in *"$sub"*) status=$st; body=$bd; break ;; esac
  done <"$FAKE/routes"
fi
printf '%s' "$body" >"$out"
printf '%s' "$status"
EOF
chmod +x "$W/fakecurl"
export OOMM_CURL="$W/fakecurl"
route() { printf '%s\t%s\t%s\t%s\n' "$1" "$2" "$3" "$4" >>"$FAKE/routes"; }
calls() { cat "$FAKE/calls" 2>/dev/null | grep -c "$1"; }
ncalls() { cat "$FAKE/calls" 2>/dev/null | wc -l | tr -d ' '; }
setup_repo() {   # DIR TRACKER-JSON
  new_repo "$1"; cd "$1" || exit 1
  jq --argjson t "$2" '.tracker = $t | .initialized = true' .oomm/config.json >c.tmp && mv c.tmp .oomm/config.json
  git add -A; git commit -qm init
  export FAKE="$1.fake"; mkdir -p "$FAKE"
}

# ================================================================ Jira
setup_repo "$W/jira" '{"type":"Jira","url":"https://acme.atlassian.net/","project_key":"ABC","comments":true,"statuses":{"implement":"In Progress","done":"Done"},"types":{}}'
export JIRA_EMAIL=dev@x.io JIRA_API_TOKEN=sekret123
route GET '/issue/ABC-7?fields=status' 200 '{"fields":{"status":{"name":"To Do"}}}'
route GET '/issue/ABC-7/transitions' 200 '{"transitions":[{"id":"11","name":"Stop","to":{"name":"To Do"}},{"id":"21","name":"Start work","to":{"name":"In Progress"}}]}'
route GET '/issue/ABC-7?' 200 '{"fields":{"summary":"Invoice export times out","issuetype":{"name":"Bug"},"status":{"name":"To Do"},"labels":["billing"],"description":"Steps: export 10k rows, wait 30s."}}'
route GET '/issue/ABC-8?' 200 '{"fields":{"summary":"Payment reminders","issuetype":{"name":"Story"},"status":{"name":"To Do"},"labels":[],"description":null}}'
route GET '/rest/api/2/myself' 200 '{"displayName":"Dev One"}'
route GET '/issue/ABC-404' 404 '{"errorMessages":["Issue does not exist"]}'

t "jira: validate" 0 "$(O validate >/dev/null; echo $?)"
git switch -qc fix/ABC-7
out=$(O import abc-7 2>&1); rc=$?
t "jira: import exit" 0 "$rc"
t "jira: import says the type" 1 "$(echo "$out" | grep -c 'is a Bug (To Do): creating it as a bug')"
t "jira: id is the key" bug "$(fmv ABC-7 tier)"
t "jira: title from the ticket" "Invoice export times out" "$(fmv ABC-7 title)"
t "jira: ticket field" ABC-7 "$(fmv ABC-7 ticket)"
t "jira: ticket.md has the description" 1 "$(grep -c 'Steps: export 10k rows' docs/work/ABC-7/ticket.md)"
t "jira: ticket.md has the link" 1 "$(grep -c '^url: https://acme.atlassian.net/browse/ABC-7$' docs/work/ABC-7/ticket.md)"
t "jira: says where it's linked" 1 "$(echo "$out" | grep -c 'Linked to Jira ABC-7: https://acme.atlassian.net/browse/ABC-7')"
t "jira: fetched once (no refetch in new)" 1 "$(calls 'GET https://acme.atlassian.net/rest/api/2/issue/ABC-7?fields=summary')"
t "jira: created comment posted" 1 "$(calls 'POST https://acme.atlassian.net/rest/api/2/issue/ABC-7/comment')"
t "jira: comment names the tier" 1 "$(grep -c 'work item created as a bug' "$FAKE/bodies")"
t "jira: Cloud basic auth on stdin" 1 "$(grep -c "Authorization: Basic $(b64 'dev@x.io:sekret123')" "$FAKE/auth" | awk '{print ($1 > 0)}')"
t "jira: token never in argv" 0 "$(grep -c sekret123 "$FAKE/argv")"
t "jira: requirement not mapped: no transition" 0 "$(calls transitions)"

echo "# Requirement" >docs/work/ABC-7/requirement.md
O advance ABC-7 "Reproduced" >/dev/null 2>&1
t "jira: advance comments" 2 "$(calls '/ABC-7/comment')"
t "jira: advance comment text" 1 "$(grep -c 'finished requirement (Reproduced)' "$FAKE/bodies")"
echo "# Plan" >docs/work/ABC-7/plan.md
O approve ABC-7 plan --quote "Looks right, go" >/dev/null 2>&1
t "jira: approve comment has the words" 1 "$(grep -c 'plan approved by Dev One: \\"Looks right, go\\"' "$FAKE/bodies")"
echo "# Impl plan" >docs/work/ABC-7/implementation-plan.md
O approve ABC-7 impl-plan --quote "go" >/dev/null 2>&1
t "jira: now implementing" implement "$(fmv ABC-7 phase)"
t "jira: transition looked up" 1 "$(calls 'GET https://acme.atlassian.net/rest/api/2/issue/ABC-7/transitions')"
t "jira: transition posted" 1 "$(calls 'POST https://acme.atlassian.net/rest/api/2/issue/ABC-7/transitions')"
t "jira: transition id by target status" 1 "$(grep -c '"id": "21"' "$FAKE/bodies")"

# already in the mapped status: no transition
sedi 's/"To Do"}}}$/"In Progress"}}}/' "$FAKE/routes"
O tracker sync ABC-7 >/dev/null 2>&1
t "jira: already there: no second transition" 1 "$(calls 'POST https://acme.atlassian.net/rest/api/2/issue/ABC-7/transitions')"

# the tracker is down: the work item still moves, one attempt only, retry command offered
n=$(ncalls)
out=$(FAKE_DOWN=1 O reset ABC-7 plan "Rethink the approach" 2>&1); rc=$?
t "jira down: reset still works" 0 "$rc"
t "jira down: phase moved" plan "$(fmv ABC-7 phase)"
t "jira down: warning" 1 "$(echo "$out" | grep -c "tracker: couldn't comment on ABC-7: couldn't reach https://acme.atlassian.net")"
t "jira down: retry hint" 1 "$(echo "$out" | grep -c 'oomm.sh tracker sync ABC-7')"
t "jira down: one attempt" $((n + 1)) "$(ncalls)"

# no token: a warning, no call
n=$(ncalls)
out=$(env -u JIRA_API_TOKEN $B .oomm/oomm.sh tracker sync ABC-7 2>&1); rc=$?
t "jira no token: exit 0" 0 "$rc"
t "jira no token: says what to set" 1 "$(echo "$out" | grep -c 'set JIRA_API_TOKEN')"
t "jira no token: no call" "$n" "$(ncalls)"

# Data Center: no email -> Bearer token
: >"$FAKE/auth"
env -u JIRA_EMAIL $B .oomm/oomm.sh tracker sync ABC-7 >/dev/null 2>&1
t "jira DC: bearer token" 1 "$(grep -c 'Authorization: Bearer sekret123' "$FAKE/auth" | awk '{print ($1 > 0)}')"

# OOMM_TRACKER=off: links locally, never calls
n=$(ncalls)
OOMM_TRACKER=off O new ABC-9 feature "Offline item" >/dev/null 2>&1
t "off: auto-linked locally" ABC-9 "$(fmv ABC-9 ticket)"
t "off: no call" "$n" "$(ncalls)"
t "off: no snapshot" no "$([ -f docs/work/ABC-9/ticket.md ] && echo yes || echo no)"

# an id like ABC-8 links itself; a dated id doesn't; another project's key doesn't
O new ABC-8 feature "Payment reminders" >/dev/null 2>&1
t "auto-link by id" ABC-8 "$(fmv ABC-8 ticket)"
t "auto-link: snapshot, null description" 1 "$(grep -c '(no description)' docs/work/ABC-8/ticket.md)"
n=$(ncalls)
O new 2026-12-03-local-thing tech "Local thing" >/dev/null 2>&1
t "dated id: not linked" none "$(fmv 2026-12-03-local-thing ticket)"
O new XYZ-1 tech "Other project" >/dev/null 2>&1
t "other project key: not linked" none "$(fmv XYZ-1 ticket)"
t "unlinked items: no calls" "$n" "$(ncalls)"
echo "# R" >docs/work/XYZ-1/requirement.md
O advance XYZ-1 "x" >/dev/null 2>&1
t "unlinked advance: no calls" "$n" "$(ncalls)"
t "--ticket rejects a bad key" 1 "$(O new X-2 feature t --ticket 'not a key' >/dev/null 2>&1; echo $?)"
t "import of a missing ticket fails" 1 "$(O import ABC-404 >/dev/null 2>&1; echo $?)"
t "missing ticket: nothing created" no "$([ -d docs/work/ABC-404 ] && echo yes || echo no)"

# link an existing item, show, status, check, doctor
O tracker link 2026-12-03-local-thing ABC-8 >/dev/null 2>&1
t "link sets the ticket" ABC-8 "$(fmv 2026-12-03-local-thing ticket)"
t "link is logged" 1 "$(grep -c 'Linked to Jira ABC-8' docs/work/2026-12-03-local-thing/log.md)"
out=$(O tracker show ABC-7)
t "show: suggested tier" 1 "$(echo "$out" | grep -c 'id ABC-7, tier bug')"
t "show: already linked" 1 "$(echo "$out" | grep -c 'Already linked to work item ABC-7')"
t "status shows the ticket" 1 "$(O status ABC-7 | grep -c 'Ticket: ABC-7 · https://acme.atlassian.net/browse/ABC-7')"
t "check connects" 1 "$(O tracker check | grep -c 'connected (Dev One)')"
t "doctor: credentials found" 1 "$(O doctor 2>/dev/null | grep -c 'tracker: Jira, credentials found')"
t "doctor: no credentials" 1 "$(env -u JIRA_API_TOKEN $B .oomm/oomm.sh doctor 2>/dev/null | grep -c 'no credentials here')"

# comments off: status moves still happen, no comments
jq '.tracker.comments = false' .oomm/config.json >c.tmp && mv c.tmp .oomm/config.json
n=$(calls '/comment')
O tracker sync ABC-8 >/dev/null 2>&1
t "comments off: no comment" "$n" "$(calls '/comment')"

# validation
cp .oomm/config.json good.json
jq '.tracker.statuses = {"shipping": "Done"}' good.json >.oomm/config.json
t "validate: unknown phase in statuses" 1 "$(O validate 2>&1 | grep -c "unknown phase 'shipping'")"
jq '.tracker.url = ""' good.json >.oomm/config.json
t "validate: jira needs a url" 1 "$(O validate >/dev/null 2>&1; echo $?)"
jq '.tracker.url = "http://jira.example.com"' good.json >.oomm/config.json
t "validate: warns about an http url" 1 "$(O validate 2>&1 | grep -c 'sent unencrypted')"
jq '.tracker.types = {"Story": "epicness"}' good.json >.oomm/config.json
t "validate: unknown tier in types" 1 "$(O validate 2>&1 | grep -c "unknown tier 'epicness'")"
jq '.tracker.type = "trello"' good.json >.oomm/config.json
t "validate: unsupported tracker" 1 "$(O validate 2>&1 | grep -c "isn't supported")"
jq '.tracker.types = {"Story": "spike"}' good.json >.oomm/config.json
t "types override the default tier" spike "$(O tracker show ABC-8 | sed -n 's/.*tier \([a-z]*\) .*/\1/p')"
mv good.json .oomm/config.json
unset JIRA_EMAIL JIRA_API_TOKEN

# ================================================================ GitHub Issues
setup_repo "$W/gh" '{"type":"GitHub Issues","url":"","project_key":"","statuses":{"review":"label:in-review","qa":"label:in-qa","done":"closed"}}'
git remote add origin git@github.com:acme/invoicer.git
export GH_TOKEN=ghtok
route GET '/repos/acme/invoicer/issues/12' 200 '{"title":"Add CSV export","state":"open","labels":[{"name":"enhancement"}],"body":"As a user I want CSV.","html_url":"https://github.com/acme/invoicer/issues/12"}'
route GET '/repos/acme/invoicer/issues/13' 200 '{"title":"Crash on save","state":"open","labels":[{"name":"bug"}],"body":null,"html_url":"https://github.com/acme/invoicer/issues/13"}'
route DELETE '/labels/in-review' 404 '{"message":"Label does not exist"}'
t "gh: validate" 0 "$(O validate >/dev/null; echo $?)"
git switch -qc feature/GH-12
O import '#12' >/dev/null 2>&1
t "gh: id" feature "$(fmv GH-12 tier)"
t "gh: ticket is the number" 12 "$(fmv GH-12 ticket)"
t "gh: repo from the origin remote" 1 "$(calls 'GET https://api.github.com/repos/acme/invoicer/issues/12')"
t "gh: comment posted" 1 "$(calls 'POST https://api.github.com/repos/acme/invoicer/issues/12/comments')"
t "gh: bearer token" 1 "$(grep -c 'Authorization: Bearer ghtok' "$FAKE/auth" | awk '{print ($1 > 0)}')"
t "gh: link" 1 "$(O status GH-12 | grep -c 'Ticket: #12 · https://github.com/acme/invoicer/issues/12')"
setfm GH-12 phase qa
O tracker sync GH-12 >/dev/null 2>&1
t "gh: other mapped label removed (404 is fine)" 1 "$(calls 'DELETE https://api.github.com/repos/acme/invoicer/issues/12/labels/in-review')"
t "gh: label added" 1 "$(calls 'POST https://api.github.com/repos/acme/invoicer/issues/12/labels')"
t "gh: label body" 1 "$(grep -c '"in-qa"' "$FAKE/bodies")"
setfm GH-12 phase done
O tracker sync GH-12 >/dev/null 2>&1
t "gh: done closes the issue" 1 "$(calls 'PATCH https://api.github.com/repos/acme/invoicer/issues/12 ')"
t "gh: closed body" 1 "$(grep -c '"state": "closed"' "$FAKE/bodies")"
t "gh: bug label -> bug tier" 1 "$(O tracker show GH-13 | grep -c 'id GH-13, tier bug')"
jq '.tracker.statuses.qa = "In QA"' .oomm/config.json >c.tmp && cp .oomm/config.json good.json && mv c.tmp .oomm/config.json
t "gh: validate rejects workflow states" 1 "$(O validate 2>&1 | grep -c 'on GitHub a status is open, closed or label')"
mv good.json .oomm/config.json
unset GH_TOKEN

# ================================================================ Azure Boards
setup_repo "$W/az" '{"type":"azure","url":"https://dev.azure.com/acme","project_key":"My Proj","statuses":{"implement":"Active"}}'
export AZURE_DEVOPS_PAT=azpat
route GET '/My%20Proj/_apis/wit/workitems/5?' 200 '{"fields":{"System.Title":"Login timeout","System.WorkItemType":"Bug","System.State":"New","Microsoft.VSTS.TCM.ReproSteps":"<div>Open &amp; wait<br>30s</div>"}}'
t "az: validate" 0 "$(O validate >/dev/null; echo $?)"
git switch -qc fix/AB-5
O import 'AB#5' >/dev/null 2>&1
t "az: id" bug "$(fmv AB-5 tier)"
t "az: ticket" 5 "$(fmv AB-5 ticket)"
t "az: HTML repro steps as text" 1 "$(grep -c '^Open & wait$' docs/work/AB-5/ticket.md)"
t "az: line break kept" 1 "$(grep -c '^30s$' docs/work/AB-5/ticket.md)"
t "az: comment url" 1 "$(calls 'POST https://dev.azure.com/acme/My%20Proj/_apis/wit/workItems/5/comments')"
t "az: PAT as basic auth" 1 "$(grep -c "Authorization: Basic $(b64 ':azpat')" "$FAKE/auth" | awk '{print ($1 > 0)}')"
t "az: link" 1 "$(O status AB-5 | grep -c 'AB#5 · https://dev.azure.com/acme/My%20Proj/_workitems/edit/5')"
setfm AB-5 phase implement
O tracker sync AB-5 >/dev/null 2>&1
t "az: state patched as JSON Patch" 1 "$(calls 'PATCH https://dev.azure.com/acme/My%20Proj/_apis/wit/workitems/5?api-version=7.1 application/json-patch+json')"
t "az: state value" 1 "$(grep -c '"value": "Active"' "$FAKE/bodies")"
jq '.tracker.project_key = ""' .oomm/config.json >c.tmp && mv c.tmp .oomm/config.json
t "az: validate needs the project" 1 "$(O validate >/dev/null 2>&1; echo $?)"
unset AZURE_DEVOPS_PAT

# ================================================================ no tracker: nothing changes
setup_repo "$W/none" '{"type":"none","project_key":"","url":""}'
git switch -qc feature/ABC-1
O new ABC-1 feature "No tracker" >/dev/null 2>&1
t "none: not linked" none "$(fmv ABC-1 ticket)"
t "none: no calls" 0 "$(ncalls)"
t "none: --ticket explains" 1 "$(O new ABC-2 feature x --ticket ABC-2 2>&1 | grep -c 'needs a tracker')"
t "none: import explains" 1 "$(O import ABC-2 2>&1 | grep -c 'no tracker is configured')"
t "none: check explains" 1 "$(O tracker check | grep -c 'No tracker configured')"

finish tracker
