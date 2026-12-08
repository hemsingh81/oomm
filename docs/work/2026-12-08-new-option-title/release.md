# Release: oomm.sh new takes an option as the title

## Definition of Done
- [x] `no_flag` on new's id, tier, title, `--parent` and `--ticket` values (template/.oomm/oomm.sh)
- [x] Review approved, findings fixed (review.md); QA passed with the full suite (qa.md)
- [x] CHANGELOG Unreleased; improvement page updated

## Pull request
"oomm.sh new: refuse an option where the title goes". The old root pr-status check (1.2.6) fails a
branch whose item is done; it is not required.

## Rollout and rollback
Ships in 1.2.7 (next). Revert the merge to roll back.
