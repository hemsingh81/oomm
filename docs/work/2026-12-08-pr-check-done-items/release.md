# Release: PR check fails a branch whose work item is done

## Change summary
`oomm-pr-status.sh` accepts a branch whose items are all done with an approved release (and no path rule
on their tier); the release check still blocks code changed after the approval.

## Definition of Done
- [x] Root cause and fix as planned (plan.md); review approved, 3 findings fixed (review.md)
- [x] QA passed (qa.md); tests/ci.sh 96/96 on bash 5 and 3.2
- [x] CI test jobs green on PR #19 (Ubuntu with shellcheck, macOS bash 3.2)
- [x] Known issue marked fixed; CHANGELOG

## Version and changelog
CHANGELOG Unreleased; ships in 1.2.7. No npm publish until asked.

## Rollout
Merge to main; projects get it with `oomm.sh upgrade` after 1.2.7. This repository's own check needs its
root `.oomm` upgraded.

## Rollback
Revert the merge commit.

## Approval
Recorded by `oomm.sh approve`, not here.
