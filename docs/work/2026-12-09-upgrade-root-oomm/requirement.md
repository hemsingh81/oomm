# Requirement: Upgrade this repository's own Oomm to 1.2.7

## Request
This repository uses Oomm on itself (dogfooding, #16). Its installed copy at the root (`.oomm/`,
`.agents/`, `.claude/`, `AGENTS.md`) is v1.2.6, while the product in `template/` is now v1.2.7 (PR 23).
Upgrade the root copy to 1.2.7.

## Why
The root 1.2.6 copy runs this repository's hooks, git pre-commit hook and pull request check, and has
bugs fixed in 1.2.7:
- the pre-commit hook and `pr-status` treat a branch whose items are all done as having no work item
  (`docs/known-issues/pr-check-done-items.md`), so every merged PR shows a failing `pr-status` and code
  must be committed before the closing approval;
- new work items keep `# <title>` as the heading;
- the prompt hook reads a subagent's report as the user's approval, and misreads "First, tell me…";
- `oomm.sh related` is missing, so the skills here can't use it.

## Goal
- `.oomm/VERSION` is 1.2.7 and the root files match what `install.sh --upgrade` produces from `template/`.
- The project's own config, docs and instructions (`.oomm/config.json`, `docs/`, the root `CLAUDE.md`
  note after the end marker) are unchanged.
- This PR's `pr-status` check passes once the item is done.

## Out of scope
The demo repository (next item), the v1.2.7 tag and npm publish.
