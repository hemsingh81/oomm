# QA: oomm.sh new takes an option as the title

**Tester:** qa subagent (no write tool; recorded by the author) · **Against:** `main` · **Date:** 2026-12-08

## Verdict
pass

| ID | Result | Evidence |
|----|--------|----------|
| Repro refused, nothing created | pass | scratch repo: `oomm: '--parent' looks like an option, not a value this command takes. Run: oomm.sh new --help`, rc 1; no `docs/work/X-2` |
| e2e checks (refused, nothing created, single-dash title, option as --parent's value) | pass | `e2e: PASS=217 FAIL=0` |

Exploratory: `new X-5 --bug t`, `new -- bug t`, `new X-6 bug --`, `--parent --ticket` and `--ticket --parent`
all refused; `new X-7 bug "-5% faster"` created; nothing else created.

## Full suite
`bash tests/run-all.sh`, exit 0: e2e 217, tools 119, ci 96, install 59, init 42, reports 43, related 37,
tracker 89, demo 13, all FAIL=0. shellcheck skipped locally (CI runs it).
