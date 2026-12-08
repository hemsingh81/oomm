# QA: Dogfooding fixes

**Tester:** qa subagent (no write tool; its report is recorded here by the author) · **Date:** 2026-12-08
· **Against:** `main`, uncommitted working tree

## Verdict
pass. Conditions: shellcheck runs in CI (not installed locally); observation 1 logged as an improvement.

## Criteria (requirement "Expected" and plan.md's four approaches)
| ID | Result | Evidence |
|----|--------|----------|
| 1a | pass | `advance <id> --help` prints `advance <id> ["<note>"] [--to <phase>]…`, rc 0, phase and log unchanged (e2e + by hand) |
| 1b | pass | `advance X --bogus`, `advance X --`, `reset X --x`, `wait X --x` refused: "looks like an option, not a value this command takes" (rc 1) |
| 1c | pass | `wait X "-5% latency"` accepted |
| 1d | pass | `help wait`, `status --help`, `find --help` print only that command; `route "… --help"` still routes; `bogus --help` fails |
| 1e | pass | `advance X --to` refused ("needs a value"/"--to needs a phase") instead of looping |
| 2a | pass | "First tell me what we are trying to fix exactly ?" → question (eval + e2e) |
| 2b | pass | relayed `agent-message` / "[subagent hand-back]" reports containing "approve" → agent hint, not approval |
| 2c | pass | "please do the cleanup…", "now have a look…" → no hint; "so please approve the plan for X-1" → approval; "First, fix the login bug" → defect |
| 3a | pass | `new X-1 bug "Login #5 | bug"` → heading `# Login #5 / bug`; front-matter comments untouched |
| 3b | pass | e2e "heading keeps & # and \" |
| 3c | pass | log row "Waiting on: see #17"; front matter still drops `#` by design |
| 4 | pass (documented) | root CLAUDE.md "Working on Oomm itself"; improvement page Outcome |

## Full suite
`bash tests/run-all.sh`, exit 0:
```
shellcheck: SKIPPED: not installed
e2e: PASS=213 FAIL=0
tools: PASS=119 FAIL=0
ci: PASS=96 FAIL=0
install: PASS=59 FAIL=0
init: PASS=42 FAIL=0
reports: PASS=43 FAIL=0
related: PASS=37 FAIL=0
tracker: PASS=89 FAIL=0
demo: PASS=13 FAIL=0
routing evals: 165 passed, 0 failed
All suites passed.
```

## Observations (not blockers)
1. `oomm.sh new X-2 bug --parent` (no title) makes an item titled "--parent". Same class as fix 1; not in
   the plan. Logged in docs/improvements/engine-flags-as-notes.md (Outcome, not done).
2. A user who pastes an agent report into their own message gets the agent hint, which says to ask: safe.
3. plan.md's wording for "so tell me why the build fails" differs from the eval (bug); recorded in
   *Context and decisions*.
