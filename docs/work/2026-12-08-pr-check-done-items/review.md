# Review: PR check fails a branch whose work item is done

**Reviewer:** reviewer subagent · **Diff:** `main...fix/2026-12-08-pr-check-done-items` (uncommitted) · **Date:** 2026-12-08

## Verdict
approve. The reviewer checked whether the relaxed check can let unapproved code merge: code changed after
the release approval, tiers without a release gate, a done item beside an active one, missing earlier
approvals or expedites, `approvals_via_pr`, a reused branch name. All stay blocked, except finding 1.

## Findings
| # | Severity | File:line | Standard (§) | Problem | Failure scenario | Fix | Status |
|---|----------|-----------|--------------|---------|------------------|-----|--------|
| 1 | should-fix | template/.oomm/ci/oomm-pr-status.sh:66 | §1 correctness | Skipping the file check also dropped the tier's `process.path_rules` | a path-limited, release-gated tier changes other code, closes, and merges | keep the file check when the tier has a path rule | fixed; test "a done item keeps its tier's path rule" (fails without the fix) |
| 2 | nit | docs/known-issues/pr-check-done-items.md:20 | docs | Cause section broader than the fix | misleading | reworded | fixed |
| 3 | nit | tests/ci.sh:164-170 | tests | late-change case only tested on a done item; done+active not pinned | coverage | added both tests | fixed |

## Re-review
Author checked: tests/ci.sh 96/96 on bash 5 and /bin/bash 3.2; the new path-rule test fails with the
fix removed.
