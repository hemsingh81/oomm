# QA: Steady timing for the related speed test

**Tester:** qa subagent (no write tool; recorded by the author) · **Against:** `main` · **Date:** 2026-12-08

## Verdict
pass

| ID | Result | Evidence |
|----|--------|----------|
| A1 steady | pass | `bash tests/related.sh` 6 runs: `related: PASS=37 FAIL=0` each |
| A2 bash 3.2 | pass | `/bin/bash tests/related.sh` (GNU bash 3.2.57): `related: PASS=37 FAIL=0` |
| A3 still catches a slowdown | pass | scratch copy with 2.5 s added to each timed run: `FAIL: speed: under 2 s with 200 items and 100 pages (fastest of 3: 3.069s)` |
| A4 only the test changed | pass | `git status --short`: ` M tests/related.sh`, the work item folder |

Not checked: behaviour on a loaded CI runner (the PR's macOS job is the real check). Full suite not run
(only `tests/related.sh` changed).
