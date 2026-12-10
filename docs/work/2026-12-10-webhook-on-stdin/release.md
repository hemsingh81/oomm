# Release: Slack and Teams webhook address is passed on the curl command line

## Change summary
`oomm.sh notify` gives curl the Slack or Teams webhook address on standard input (`curl -K -`), escaped,
instead of as an argument, so it never shows in a process listing.

## Definition of Done
- [x] Fix as planned (plan.md); review approved in round 2 (review.md)
- [x] QA passed (qa.md): real `ps` check, reports 45/0, all suites pass on bash 3.2
- [ ] CI green on the pull request (Ubuntu bash 5 with shellcheck, macOS bash 3.2)
- [x] Docs: known issue fixed, overview and test strategy updated, improvement logged for newlines; CHANGELOG

## Version and changelog
CHANGELOG Unreleased; ships in the next version. No npm publish or tag until asked.

## Rollout
Merge to main; projects get it with `oomm.sh upgrade` after the next release. This repository's root
`.oomm` updates with that upgrade.

## Rollback
Revert the merge commit.

## Approval
Recorded by `oomm.sh approve`, not here.
