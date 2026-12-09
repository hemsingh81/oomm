# Review: Upgrade this repository's own Oomm to 1.2.7

Reviewer: `reviewer` subagent (independent), against `chore/2026-12-09-release-1.2.7`, 2026-12-09.

**Verdict: approve.** Two documentation claims were wrong (fixed); three nits (fixed).

## Checked
- All 22 Oomm-owned upgraded files are byte-identical to `template/`; `docs/work/_templates/log.md` too;
  `AGENTS.md` differs only in the project name and description. `.oomm/install.sh` and
  `.github/workflows/oomm.yml` match; `.oomm/config.json` and `CLAUDE.md` untouched; `core.hooksPath`
  still `.oomm/githooks`.
- `oomm.sh tools check` up to date; `check` consistent; `drift` none; `related` works; `index` no diff.
- Root routing evals 156/9: all 9 expect I-3, which can't be created because the initiative tier is off
  here (`sed: docs/work/I-3/work.md: No such file`); same on 1.2.6.

## Findings
| # | Severity | Finding | Resolution |
|---|----------|---------|------------|
| 1 | should-fix | Requirement and plan said this PR's `pr-status` passes once done; the workflow runs the default branch's (1.2.6) script, so it stays red on this PR. | Fixed: requirement, plan and Handoff say so; verify the fix on the first PR after merge. |
| 2 | should-fix | Known issue, requirement and plan said the pre-commit hook no longer needs the workaround; 1.2.7 only changed `oomm-pr-status.sh`, `edit_allowed` still refuses code once all items are done. | Fixed: claims limited to the PR check; known issue says commit code before the closing approval, and that `reset <id> retro` only fits tiers with a retro. |
| 3 | nit | Regenerated `docs/*/README.md` indexes contradicted "docs untouched". | Fixed: plan and requirement mention the generated indexes; Context and decisions row. |
| 4 | nit | Plan's `tools sync --check` isn't a check (it syncs). | Fixed: `tools check`. |
| 5 | nit | Improvement page slug cut at 50 chars and date-prefixed. | Fixed: renamed `docs/improvements/routing-evals-enabled-tiers.md`, index regenerated. |
