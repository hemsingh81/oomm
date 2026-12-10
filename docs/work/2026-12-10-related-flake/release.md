# Release: related speed test fails now and then with could not parse HEAD

## Change summary
The test suites turn off git's background auto maintenance (`tests/lib.sh:14-16`). On a busy machine its
repacks raced the speed test's 200 commits and deleted objects they still needed. Only tests change; nothing in
`template/`.

## Definition of Done
- [x] Fix as planned (plan.md). Review approved in round 1 (review.md); its doc findings are fixed.
- [x] QA passed (qa.md): 16 parallel related runs clean; full suite passes on bash 3.2
- [ ] CI green on the pull request (Ubuntu bash 5 with shellcheck, macOS bash 3.2)
- [x] Docs: known issue fixed with its cause, test strategy and standards updated, CHANGELOG entry.

## Version and changelog
CHANGELOG Unreleased, under the tests. It ships with the next version. No npm publish or tag until asked.

## Rollout
Merge to main. Contributors and CI get it at once; users aren't affected.

## Rollback
Revert the merge commit.

## Approval
Recorded by `oomm.sh approve`, not here.
