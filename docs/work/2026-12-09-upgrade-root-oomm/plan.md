# Plan: Upgrade this repository's own Oomm to 1.2.7

## Approach
Run the product's own upgrade path from this clone: `bash install.sh . --upgrade --no-init`. It replaces
only the files Oomm owns and keeps the project's config, docs and instructions. (`oomm.sh upgrade` would
download a published release; 1.2.7 isn't published yet, so use the local installer, which is what it
runs anyway.)

A dry run in a temporary worktree changed 24 files, all Oomm-owned:
- engine: `.oomm/{oomm,lib,init,reports,tools,tracker}.sh`, `.oomm/hooks/prompt-context.sh`,
  `.oomm/ci/oomm-pr-status.sh`, `.oomm/evals/*`, `.oomm/VERSION`, new `.oomm/related.sh`;
- reviewer agent (`.oomm/agents/`, `.claude/agents/`) and the intake, plan, implement and review skills
  (`.agents/skills/`, `.claude/skills/`);
- `AGENTS.md` (Oomm's section only: one line about `oomm.sh related`);
- `docs/work/_templates/log.md` (UTC time column).
`.oomm/config.json`, `CLAUDE.md` and the rest of `docs/` were untouched; `core.hooksPath` stays
`.oomm/githooks` (relative).

## Verification
- `diff -r` of each upgraded root file against `template/` shows no difference.
- `bash .oomm/oomm.sh tools check` (tool files up to date), `bash .oomm/oomm.sh check`,
  `bash .oomm/evals/run-routing-evals.sh` at the root, `oomm.sh related <this id>` works.
- The full suite (`tests/run-all.sh`) still passes (it tests `template/`, unchanged here).
- CI: required test jobs pass. `pr-status` stays red on this PR: `.github/workflows/oomm.yml` runs the
  default branch's (1.2.6) script, so the 1.2.7 fix shows on the first PR after this merges; check it there.

## Risks and rollback
- The upgrade is mechanical and reviewable in the diff; rollback is reverting the commit.
- Ordering: base branch is the 1.2.7 release branch; merge PR 23 first so this PR's diff is the upgrade only.

## Knowledge base impact
- `docs/known-issues/pr-check-done-items.md` (already `status: fixed`): add that this repository's own
  PR check has the fix for PRs opened after this item merges; the git pre-commit hook still refuses code
  on a branch whose items are all done (not changed in 1.2.7), so commit code before the closing approval.
- `oomm.sh kb new` regenerated the register indexes (`docs/*/README.md`), which were stale; and a new
  improvement page for the routing evals. No other pages change.
