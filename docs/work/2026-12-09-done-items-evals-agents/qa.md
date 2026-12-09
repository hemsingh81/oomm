# QA: Done items in the commit hook, evals independent of tiers, shorter AGENTS.md

QA: `qa` subagent (independent), against `main`, 2026-12-09. The criteria come from requirement.md and
plan.md (this bug item has no spec). The checks ran in a scratch repository installed from the template.

**Verdict: pass. No defects.**

| # | Criterion | Result | Evidence |
|---|-----------|--------|----------|
| 1a | `approve release` refuses while code is uncommitted, and records nothing | pass | "commit the code first (or remove or git-ignore …) … Uncommitted: src/a.js src/new.js"; `release_approved` stayed false |
| 1b | Approval works with only docs uncommitted, including a non-ASCII path | pass | With `docs/café.md` uncommitted: "Approved 'release' for B-1" |
| 2a | A code commit after the release approval gets the frozen message | pass | Active item at deploy: "the release was approved, so the code is frozen. To change it: …reset B-1 implement…" |
| 2b | On a branch whose items are all done: the frozen message, not "No active work item" | pass | "B-1 is done and its release was approved, so the code is frozen…" |
| 3a | A done item without a release gate, code unchanged since it closed: the PR check passes | pass | "✅ Process check passed." |
| 3b | Code committed after the item closed fails with "reopen" | pass | "❌ Code changed after the item was closed - T-1: src/late.js changed after it moved to done. Reopen it…" |
| 3c | Closing an item with uncommitted code is refused | pass | "closing the item freezes the code as committed… Uncommitted: src/u.js"; the phase stayed `release`. Allowed once the file was removed. |
| 4 | Routing evals pass with the initiative tier off | pass | "routing evals: 165 passed, 0 failed" |
| 5 | AGENTS.md about 40% shorter; PROCESS.md exists | pass | 2,159 words, from 3,543 (−39%); PROCESS.md has 148 lines; 13 skills point to it; the install test keeps it under 2,300 words |
| 6 | `oomm.sh pack` includes PROCESS.md | pass | The output contains "Process reference" |

## Test runs
- `tests/ci.sh`: 106 passed, 0 failed.
- `tests/tools.sh`: 120 passed, 0 failed.
- `tests/install.sh`: 62 passed, 0 failed.
- The full suite passed earlier on the same code (see the log row for review → qa).
- Coverage isn't configured in this project.

## Exploratory checks
- The edit and commit hooks still block code edits under a done item, as the requirement says.
- A non-ASCII docs file isn't counted as code by the approval check or the commit hook.

## Not tested by hand
These are covered by `tests/ci.sh` instead:
- approvals made by PR comment in CI;
- `OOMM_IGNORE_FREEZE`;
- `test`-tier path rules.
