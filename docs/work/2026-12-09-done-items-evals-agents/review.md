# Review: Done items in the commit hook, evals independent of tiers, shorter AGENTS.md

Reviewer: `reviewer` subagent (independent), against `main`, 2026-12-09.

**Verdict: approve.** No blockers. It raised four should-fix findings and seven nits, and all were fixed.

## Checked
- The work item, the requirement, the plan and the full diff, plus the code around each change:
  `edit_allowed`, `work_items`, the pre-commit hook, `oomm-pr-status.sh`, the workflow,
  `oomm-pr-command.sh` and `cmd_pack`.
- `tests/ci.sh` (103/0) and `tests/install.sh` (62/0).
- Scratch experiments:
  - approving the release with only docs uncommitted works;
  - closing a trivial item with code uncommitted is then refused by the commit hook (finding 2);
  - a non-ASCII docs path comes back quoted (finding 8).
- The root copy matches `template/`. AGENTS.md is 2,136 words.
- Approvals made by PR comment run in a clean checkout, so the uncommitted-code check can't refuse them.
- The PR check fetches with `fetch-depth: 0`, so `git log -G` can find the closing commit.
- A `phase: done` edited by hand is still caught by the records check inside `pr-status`.

## Findings
| # | Severity | Finding | Resolution |
|---|----------|---------|------------|
| 1 | should-fix | `oomm.sh pack` (the brief for chat-only assistants) contained only AGENTS.md, but AGENTS.md and the skills now point to sections of PROCESS.md. | Fixed: the brief adds PROCESS.md under "Process reference". `tests/tools.sh` checks it. |
| 2 | should-fix | Closing an item with no release gate while code was uncommitted froze that code, so it could no longer be committed. | Fixed: `advance` to done on the item's branch refuses while code is uncommitted. AGENTS.md says to commit before closing. Tests: refused, then allowed once committed. |
| 3 | should-fix | SETUP.md said nothing about committing before the release approval, or about how a done item without a release gate is checked. | Fixed: one sentence each in *Approvals you can rely on*. |
| 4 | should-fix | The `oomm-release` skill didn't say to commit before the gate. | Fixed: added to step 5. |
| 5 | nit | The test "allowed with only docs uncommitted" had nothing uncommitted. | Fixed: it now leaves an uncommitted docs file with a non-ASCII name. |
| 6 | nit | No test for a done item with no release gate and a path rule. | Fixed: a test checks it is held to its paths. |
| 7 | nit | An untracked `.env` blocked the approval, and the message said to commit it. | Fixed: the message now says "commit … (or remove or git-ignore what is not part of it)". |
| 8 | nit | Non-ASCII paths were quoted, so they missed `EXEMPT_REGEX`. | Fixed: `core.quotePath=false` for every git call the engine makes. `lib.sh` sets it once through `GIT_CONFIG_*`, which needs git 2.31 or newer. The fixed test showed the PR check had the same bug: an accented docs file counted as code. |
| 9 | nit | The CHANGELOG said "trivial and test items", but in the default config trivial has a release gate. | Fixed: it now says "items without a release gate". |
| 10 | nit | AGENTS.md said every *Section* is in PROCESS.md, but some named sections are in AGENTS.md or work.md. | Fixed: the PROCESS.md sections are now named explicitly. |
| 11 | nit | Nothing checked that the eval runner's fixture tiers match the default config. | Fixed: `tests/run-all.sh` compares them. |
