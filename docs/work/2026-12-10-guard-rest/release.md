# Release: Shell guard: remaining gaps

## Change summary
The shell guard judges `git rm`/`mv`/`clean`/`reset`, stash, patch and `git am` by what they touch, also after
git's global options. It reads command names as the shell does, handles links, readable zsh globs, folded
letters (both guards), tracked ignored files and redirect words. It refuses, in every phase, `eval`, run-time
command names, unreadable patches, writes through links made in the same command, unreadable zsh groups, U+0001,
and big brace lists holding `..` or `/`. The full list is in the CHANGELOG.

## Definition of Done
- [x] Built as planned. Review approved in round 4 after three rounds of fixes, and the shellcheck quoting was re-checked (review.md).
- [x] QA passed (qa.md): every requirement row; the full suite on bash 3.2; timings within targets.
- [x] CI: Ubuntu (bash 5 with shellcheck) and macOS pass on aea5ef5. `pr-status` passes once the release is approved.
- [x] Docs: known issue updated; 7 new known issues; flow page, data model, test strategy, CHANGELOG; moved line references.

## Version and changelog
CHANGELOG Unreleased. No npm publish or tag until asked.

## Rollout
Merge to main. Projects get it with `oomm.sh upgrade` after the next release. New refusals each tell the user what
to write instead.

## Rollback
Revert the merge commit.

## Approval
Recorded by `oomm.sh approve`, not here.
