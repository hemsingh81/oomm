# Review: Steady timing for the related speed test

**Reviewer:** reviewer subagent (no write tool; recorded by the author) · **Diff:** `main...test/2026-12-08-related-speed-test` · **Date:** 2026-12-08

## Verdict
approve. Only `tests/related.sh` changed (allowed for a test item). The fastest of 3 runs removes runner
noise and still catches a real slowdown (it would be slow in every run); the fixture is the same each run;
works on bash 3.2.

## Findings
| # | Severity | Where | Problem | Fix | Status |
|---|----------|-------|---------|-----|--------|
| 1 | should-fix | work.md | heading left `# <title>` (root engine 1.2.6 bug, fixed in template/ by PR 20); Context and Handoff empty | heading set; Context row and Handoff written | fixed |
| 2 | nit | tests/related.sh:113 | starting value 9 would report "9s" if every run took longer | starts at 999 | fixed |

Note: one of the reviewer's five runs failed during the test repository's setup ("could not parse HEAD"),
before the timing check and outside this diff; the other four passed. Watched in QA.
