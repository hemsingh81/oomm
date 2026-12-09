# Review: oomm.sh new takes an option as the title

**Reviewer:** reviewer subagent (no write tool; recorded by the author) · **Diff:** `main...fix/2026-12-08-new-option-title` · **Date:** 2026-12-08

## Verdict
approve. `no_flag` runs on id, tier and title after the argument-count check and before anything is
written; the repro, a forgotten tier and an option as title are refused; a single-dash title still works.

## Findings
| # | Severity | Where | Problem | Fix | Status |
|---|----------|-------|---------|-----|--------|
| 1 | should-fix | tests/e2e.sh:354 | test used 4 arguments, so "nothing created" passed even without the fix | uses the exact repro `new X-9 bug --parent` | fixed |
| 2 | nit | oomm.sh:84 | a real title starting with `--` is refused | accepted: rephrase the title | accepted |
| 3 | nit | oomm.sh:89-90 | `--parent --ticket` took `--ticket` as the parent | `no_flag` on both values; e2e "option as --parent's value refused" | fixed |

Drift: docs/improvements/engine-small-slips.md is flagged only because its sources include oomm.sh;
its content is unaffected. e2e after fixes: `e2e: PASS=217 FAIL=0`.
