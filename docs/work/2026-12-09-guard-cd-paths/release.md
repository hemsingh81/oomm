# Release: Shell guard ignores cd when resolving the files a command writes

## Change summary
Once a shell command contains `cd`, `pushd` or `popd` (in any spelling the shell reads as one), each
relative file it writes counts as "could be any file": blocked while code may not change, allowed once it
may. Absolute paths are judged as before (code in a repository under `/tmp` is now judged as code); the block message asks for one. `work.md` stays refused after a
`cd`; a `git checkout <branch>` after a `cd` stays allowed. Commands after shell keywords are now checked.

## Definition of Done
- [x] Fix as planned (plan.md revision 2, re-approved); review approved in round 13 (review.md), including the CI fix for repositories under a temp folder
- [x] Round 9–11 tightening beyond plan item 3 recorded in *Context and decisions* (for the release approval)
- [x] QA passed twice (qa.md): e2e 277/0, all suites pass on bash 3.2
- [ ] CI green on the pull request (Ubuntu bash 5 with shellcheck, macOS bash 3.2)
- [x] Docs: flow page rows 4–5, data model, test strategy; known issue fixed; new known issue for gaps
  already on main (items 1–7); CHANGELOG Unreleased

## Version and changelog
CHANGELOG Unreleased; ships in the next version. No npm publish or tag until asked.

## Rollout
Merge to main; projects get it with `oomm.sh upgrade` after the next release. This repository's root
`.oomm` copy updates with that upgrade.

## Rollback
Revert the merge commit.

## Approval
Recorded by `oomm.sh approve`, not here.
