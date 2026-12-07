# QA: Related context for a work item

Verified by the author against the tests and a real run (not the qa subagent: the acceptance criteria map
one-to-one onto named checks in `tests/related.sh`, and the reviewer had already reproduced edge cases).

## Acceptance criteria
| ID | Result | Evidence |
|----|--------|----------|
| AC-1 | pass | `tests/related.sh` "AC-1: ADR on the shared folder" |
| AC-2 | pass | "AC-2: a page on other code is left out" |
| AC-3 | pass | "AC-3: past item with its retro", "AC-3: the other past item" |
| AC-4 | pass | "AC-4: most shared first", "AC-4: newest past item first when tied" |
| AC-5 | pass | "AC-5: limit per group", "AC-5: how many more (pages and items)" |
| AC-6 | pass | "AC-6: merged item, files from its commits", "merge commit: code committed apart from the docs" |
| AC-7 | pass | "AC-7: path from the plan", "AC-7: missing paths ignored", "plan paths: path:line and folders" |
| AC-8 | pass | "AC-8: --files adds files", "AC-8: ./ prefix accepted" |
| AC-9 | pass | "AC-9: json", "AC-9: json item fields" |
| AC-10 | pass | "AC-10: no files known", "AC-10: exit 0", "AC-10: nothing shares code" |
| AC-11 | pass | "AC-11: unknown id", "AC-11: unknown option", "bad limit", "limit 0 refused" |
| AC-12 | pass | "AC-12: oomm-intake/plan/implement/review runs it", "AC-12: AGENTS.md lists it"; reviewer agent also runs it |

## Non-functional
| Target | Measured | Result |
|--------|----------|--------|
| under 2 s with 200 items and 100 pages | "speed" check passes (`time`, `< 2.0`), bash 5 and /bin/bash 3.2 | pass |
| this repository | 0.24 s | pass |
| bash 3.2 and 5 | `tests/related.sh` 37/37 on both, three runs each | pass |

## Full test run
`bash tests/run-all.sh`: e2e 198, tools 119, ci 91, install 59, init 42, reports 43, related 37, tracker 89,
demo 13, routing evals 157: all passed. shellcheck skipped locally (not installed); CI runs it.

## Exploratory and regression checks
- On this repository, `related` for this item lists `docs/improvements/engine-flags-as-notes.md`
  (it changes `template/.oomm/oomm.sh`): the intended behaviour on real data.
- `tests/reports.sh` "log row: UTC timestamp" now runs `oomm.sh wait` and checks the new row's note.

## Defects found
| # | Description | Severity | Status |
|---|-------------|----------|--------|
| - | none beyond the review findings (fixed) | - | - |
