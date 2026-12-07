# Release: Related context for a work item

## Change summary
New read-only command `oomm.sh related <id>` (`template/.oomm/related.sh`): docs pages and past work items
that share code with a work item, ranked by shared files. Intake, plan, implement and review skills, the
reviewer agent and `AGENTS.md` use it. Also fixes a test that passed by accident (`tests/reports.sh`).

## Definition of Done
- [x] Spec AC-1..AC-12 pass (qa.md); full suite green on bash 5 and 3.2 locally
- [x] Review approved; 9 findings fixed (review.md)
- [x] Docs: SETUP (Daily use, Related context section, engine row), CHANGELOG, AGENTS.md, skills
- [ ] CI green on the pull request (shellcheck runs there)

## Version and changelog
CHANGELOG Unreleased; ships with the next release (1.2.7). No npm publish until asked.

## Release notes
"Related context: `oomm.sh related <id>` shows the ADRs, known issues and past work on the code you're
changing, and the assistants read those first."

## Rollout
Merge to main. Projects get it with `oomm.sh upgrade` after the next release.

## Rollback
Revert the merge commit; the command is additive and nothing depends on it except skill text.

## Post-release checks
Dogfooding: upgrade this repository's root `.oomm` after 1.2.7 and see that phase notes cite pages it lists.

## CI
Pull request checks: test (ubuntu, shellcheck required), test (macOS, /bin/bash), Oomm pr-status.

## PR description
See the pull request; it links `docs/work/2026-12-07-related-context/`.

## Approval
Recorded by `oomm.sh approve`, not here.
