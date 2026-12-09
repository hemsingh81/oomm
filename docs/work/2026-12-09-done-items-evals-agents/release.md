# Release: Done items in the commit hook, evals independent of tiers, shorter AGENTS.md

## Change summary
Product changes in `template/`, shipping in 1.2.8. The plan is approved, the review is approved with
all findings fixed (review.md), and QA is recorded in qa.md.

1. **Finished items and their code:**
   - `approve <id> release` refuses while code is uncommitted. So does `advance` when it closes an item
     on its own branch.
   - The hooks name the item and say it is done (and frozen when its release was approved), with how to
     reopen it. They used to say "No active work item".
   - The PR check passes a done item without a release gate while its code is unchanged since the
     commit that closed it, and still holds a path-limited tier to its paths.
2. **Routing evals:** the runner gives its fixtures Oomm's default tiers. `tests/run-all.sh` also runs
   them with the initiative tier off and the feature tier trimmed, and checks that the runner's tiers
   match the defaults.
3. **AGENTS.md:** down from 3,543 to 2,159 words. Reference material moved to the new `.oomm/PROCESS.md`.
   The skills, the prompt hook and the `pack` brief point there.
4. **File names with accents:** every git call the engine makes now lists them unquoted.

This repository's own copy is upgraded in the same PR.

## Definition of Done
- [x] Every requirement is verified, with evidence in qa.md.
- [x] Tests were written with the code. The full suite passes: e2e 217, tools 120, ci 106,
      install 62, init 42, reports 43, related 37, tracker 89, demo 13, routing evals 165 + 165.
      Shellcheck runs in CI.
- [x] Review approved, 11 findings fixed. There is no security phase in this bug tier.
- [x] Docs: CHANGELOG (Unreleased, with an upgrade note), SETUP.md, the known issue
      `pr-check-done-items` (follow-up section), and the improvement `routing-evals-enabled-tiers`
      (done, with an Outcome).
- [x] Knowledge base: every page listed in the plan is updated.
- [x] No secrets, debug code or untracked TODOs.
- [ ] CI green on the PR (pasted below once the PR is open).

## Version and changelog
This merges into Unreleased. A separate trivial PR then bumps the version to 1.2.8, as for 1.2.7, with
no tag and no npm publish until Hem asks.

**Upgrade note:** commit the code before approving a release or closing an item.

## Release notes
See the Unreleased section in `CHANGELOG.md`.

## Rollout
| # | Step | Environment | Who | Done |
|---|------|-------------|-----|------|
| 1 | Merge this PR (after the release approval and a yes) | GitHub | Hem / Claude | |
| 2 | 1.2.8 version PR | GitHub | Claude | |
| 3 | Tag v1.2.8 and publish to npm | npm | only when Hem asks | |

## Rollback
Revert the merge commit. The new behaviour adds checks and changes messages only; no data is involved.

## Post-release checks
| Signal | Baseline | Acceptable | Watch for |
|--------|----------|------------|-----------|
| `pr-status` on this PR and the next ones | failed on done items (PRs 20–23) | passes | a red check on a done item whose code is unchanged |

## CI
```
(pasted after the PR is open)
```
