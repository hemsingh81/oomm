# Release: Dogfooding fixes

## Definition of Done
- [x] Four fixes in `template/` (engine, prompt hook), per plan.md; reviewer approved, findings fixed (review.md)
- [x] Tests: e2e 213, routing evals 165, every suite passes (qa.md); shellcheck runs in CI
- [x] Docs: CHANGELOG Unreleased, SETUP routing kinds, root CLAUDE.md note, four improvement pages done
- [x] Tool files regenerated (`tools sync`); no generated file edited by hand

## Pull request
Title: "Dogfooding fixes: options as notes, routing misreads, heading and #, duplicate skills".
Body: the four fixes (from CHANGELOG), tests, and the note below.

**Note on this repository's own PR check:** it runs the root `.oomm` (1.2.6), which fails a branch whose
item is done (fixed in `template/` by #19, not yet in the root copy). Approving the release closes this
bug item, so that check is expected to fail; it is not a required check. The required test jobs must pass.

## Rollout and rollback
Ships in the next release (1.2.7, not yet tagged; npm publish only when asked). Roll back by reverting
the merge commit.
