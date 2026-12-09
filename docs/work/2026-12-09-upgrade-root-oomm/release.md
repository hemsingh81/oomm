# Release: Upgrade this repository's own Oomm to 1.2.7

## Change summary
This repository's installed Oomm (`.oomm/`, `.agents/`, `.claude/`, Oomm's section of `AGENTS.md`,
`docs/work/_templates/log.md`) goes from 1.2.6 to 1.2.7, produced by `install.sh . --upgrade --no-init`
from `template/`. Review approved (review.md), all findings fixed. No security phase or QA on this tier.

## Definition of Done
- [x] Upgraded files byte-identical to `template/` (reviewer checked all 22); project config untouched.
- [x] Tests: `template/` is unchanged here, so the product suite is unaffected; required CI test jobs run on the PR.
- [x] Review approved.
- [x] Docs: known issue `pr-check-done-items` updated; improvement `routing-evals-enabled-tiers` logged;
      indexes regenerated; `oomm.sh drift` clean. No CHANGELOG entry: this is not a product change.
- [x] `oomm.sh tools check`, `oomm.sh check` pass. Root routing evals 156/9: same 9 as 1.2.6, caused by
      the initiative tier being off here (improvement logged), not by the upgrade.
- [ ] CI green: required test jobs, see below. `pr-status` is expected red on this PR (it runs main's
      1.2.6 script).

## Version and changelog
No product version change (1.2.7 is released in PR 23). `.oomm/VERSION` here becomes 1.2.7.

## Release notes
For people working on this repository: the prompt hook no longer takes an agent's report as an approval,
new work items get their title as the heading, `oomm.sh related` and per-command `--help` work at the
root, and from the next pull request on, a branch whose items are done passes `pr-status`. The git
pre-commit hook still refuses code once all of a branch's items are done: commit code before the closing
approval.

## Rollout
| # | Step | Environment | Who | Done |
|---|------|-------------|-----|------|
| 1 | Merge PR 23 (1.2.7 release) | GitHub | Claude, on Hem's "merge PR 23 once checks pass" | |
| 2 | Merge this PR (needs Hem's yes) | GitHub | Hem / Claude | |
| 3 | Teammates pull; nothing else to install (`core.hooksPath` unchanged) | clones | everyone | |
| 4 | Check that the next PR's `pr-status` passes once its item is done | GitHub | Claude | |

**Communication:** none beyond this PR.

## Rollback
Revert the upgrade commit(s) on main; the root returns to 1.2.6. No data involved.

## Post-release checks
| Signal | Baseline | Acceptable | Watch for |
|--------|----------|------------|-----------|
| `pr-status` on the next PR with a done item | fails ("No active work item") | passes | still failing: compare main's `.oomm/ci/oomm-pr-status.sh` with template |

## CI
```
pr-status	pass
test (macos-latest, /bin/bash)	pass
test (ubuntu-latest, 1)	pass
```
`pr-status` passed even on main's 1.2.6 script: this PR changes only always-editable files (`.oomm/`,
`.agents/`, `.claude/`, `AGENTS.md`, `docs/`), so its per-file check has nothing to refuse. The 1.2.7
done-items fix is still to be seen on the next PR that changes code.
