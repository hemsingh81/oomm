# QA: Slack and Teams webhook address is passed on the curl command line

Run by the `qa` subagent on 2026-12-10 against `main`, on `/bin/bash` 3.2. Verdict: **pass**, no defects
in this item.

## Acceptance criteria
| Criterion (requirement *Expected*) | Evidence | Result |
|---|---|---|
| The address never appears in a process's arguments | Real curl to a local server (`OOMM_SLACK_WEBHOOK='http://127.0.0.1:8765/SECRETTOKEN123' … notify test`), `ps -axww -o args` polled while curl ran: `curl -sS -K - -m 15 -o /dev/null -w %{http_code} -H Content-Type: application/json --data {…}`, no address; the server received `/SECRETTOKEN123`. Control: the old `notify.sh` showed the address in `ps` | pass |
| Same output on success | `notify: posted to slack (1 item(s)).`, exit 0 | pass |
| Same output on failure | HTTP 500: `couldn't post to slack (HTTP 500)` + `nothing else was affected.`, exit 0; unreachable host: `HTTP 000`, exit 0 | pass |
| Special characters in the address | Real run with `/a"b` posted, server saw `/a"b`; test "quotes and backslashes escaped for curl" | pass |
| Same messages to both targets | reports tests "both posted", "slack mentions", "teams card", "no email in messages" | pass |

## Full test run
`bash tests/run-all.sh` on a heavily loaded machine (load 11–14, other suites running at once): every
suite passed except the `related` speed check (`fastest of 3: 3.938s`, limit 2 s). Run alone,
`bash tests/related.sh` gave `related: PASS=37 FAIL=0`. That flake is the open known issue being fixed
next (`docs/known-issues/2026-12-09-related-speed-test-fails-now-and-then-with-could-n.md`).
```
e2e: PASS=277 FAIL=0
tools: PASS=120 FAIL=0
ci: PASS=106 FAIL=0
install: PASS=62 FAIL=0
init: PASS=42 FAIL=0
reports: PASS=45 FAIL=0
related: PASS=37 FAIL=0   (run alone)
tracker: PASS=89 FAIL=0
demo: PASS=14 FAIL=0
routing evals: 165 passed, 0 failed (both configurations)
```
shellcheck isn't installed here; it runs in the Ubuntu CI job.

## Defects found
None in this item. Note: this repository's own installed copy (`.oomm/notify.sh`) is still the old
version; it updates when the root `.oomm` is upgraded after the next release.
