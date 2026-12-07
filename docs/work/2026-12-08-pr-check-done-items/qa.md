# QA: PR check fails a branch whose work item is done

## Acceptance criteria
| ID | Result | Evidence |
|----|--------|----------|
| Bug fixed: done item with approved release, unchanged code, passes | pass | tests/ci.sh "release gate: a done item with an approved release merges" (failed before the fix: rc 1, "Code changed without") |
| Code changed after approval still blocked (done and at release) | pass | "code changed after the approval can't merge" and "(at release)" |
| No release gate: still needs an active item | pass | "done item without a release gate: code still needs an active item" |
| Path rules still enforced | pass | "a done item keeps its tier's path rule" |
| Done beside active: active one checked | pass | "a done item beside an active one" |

## Full test run
`bash tests/run-all.sh` all passed (before the review fixes, which touch only oomm-pr-status.sh and
tests/ci.sh); tests/ci.sh 96/96 after them on bash 5 and 3.2. shellcheck runs in CI.

## Defects found
| # | Description | Severity | Status |
|---|-------------|----------|--------|
| - | none beyond review findings | - | - |
