# Plan: Done items in the commit hook, evals independent of tiers, shorter AGENTS.md

## 1. Done items

### Root cause
`edit_allowed` (`template/.oomm/lib.sh`) is shared by three callers: the AI edit hooks, the git
pre-commit hook and the per-file part of `pr-status`. It only reads *active* items (`work_items`). On a
branch whose items are all done, it says "No active work item", which is wrong advice. Two cases:
- **Tier with a release gate, release approved.** Blocking is correct: the approval froze the code.
  An active item with an approved release already gets "the code is frozen"; a done one should get the
  same message. The trap is in the workflow: `approve <id> release` freezes code that isn't committed
  yet. The PR check holds the code to what was committed when the release was approved
  (`git log -G release_approved` in `oomm-pr-status.sh`). So committing after the approval is either
  refused (the hook) or flagged as "changed after approval" (the PR check).
- **Tier without a release gate (`trivial`, `test`).** Done means every phase passed, and review was
  the last. Yet `pr-status` fails such a branch whenever it changes code, so the only way to merge is
  to merge before the last `advance`, which nobody is told.

### Changes
1. **`approve <id> release` refuses while code is uncommitted.** If any changed or untracked file
   outside the always-editable paths (`EXEMPT_REGEX`) is uncommitted, it refuses with: "Commit the code
   first: the release approval freezes the code as committed (uncommitted: a, b +n more)". Nothing is
   recorded. Approvals from PR comments run in CI on a clean checkout, so they are unaffected.
2. **`edit_allowed` on a branch whose items are all done** still refuses, with a message that fits:
   - release approved: "X is done and its release was approved, so the code is frozen. To change it:
     oomm.sh reset X implement "<reason>"…";
   - no release gate: "X is done. To change its code, reopen it (oomm.sh reset X <phase> …) or start a
     new item".

   It still returns 1, so the edit hooks and the pre-commit hook still block (Out of scope: done items
   don't reopen code). `OOMM_IGNORE_FREEZE=1` (set by `pr-status`) keeps working as now.
3. **`pr-status`: a done item without a release gate passes, if its code is unchanged since it was
   closed.** This generalises the existing `released_done` rule. Each done item is frozen at a commit:
   - with a release gate, the commit that set `release_approved: true` (as now);
   - without one, the commit that set `phase: done` (same `git log -G` lookup).

   Code changed after that commit fails, with "reopen it". Path rules (`test` tier) keep their
   per-file check. This **reverses** the decision in 2026-12-08-pr-check-done-items ("no later approval
   guards them"). The guard is now the closing commit itself: a done item's code is what it had when it
   closed, and review was its last gate.
   **Alternative:** keep today's behaviour and document "merge before the last advance" for trivial and
   test items. Rejected: every such PR shows red, and people learn to ignore the check.

### Tests (`tests/e2e.sh`, `tests/ci.sh`)
- approve release with uncommitted code: refused, nothing recorded. With only docs uncommitted: allowed.
- pre-commit hook, branch whose items are done, release approved: refused with the frozen message, not
  "No active work item".
- trivial item done: the PR check passes; the same plus a code commit after done: fails with "reopen".
- A test item done whose code is outside test paths: still fails.
- `tests/ci.sh:143` is changed from "still needs an active item" to the new rule.

## 2. Routing evals
`template/.oomm/evals/run-routing-evals.sh` already copies the project's `.oomm/` into a scratch repo
and edits its config (`.initialized = true`). It will also turn on the tiers its fixtures use (`bug`,
`feature`, `initiative`), with their phases from Oomm's defaults when the project removed them. The
defaults are kept in the runner itself; there is no separate defaults file.
**Test:** `tests/run-all.sh` runs the evals against a copy whose config has no `initiative` tier, and
all of them pass. The improvement page is closed as done.

## 3. AGENTS.md: about 40% shorter
Reference material moves out of `template/AGENTS.md` into a new **`.oomm/PROCESS.md`**. The installer
owns that file (`.oomm/*`), so upgrades replace it, and it is read only when a step needs it.
`AGENTS.md` gets a one-line pointer to it.

| Section | Stays in AGENTS.md | Moves to PROCESS.md |
|---------|--------------------|---------------------|
| In any AI tool | all | — |
| Models | the three classes, in one sentence each, and "never delegate the person's decisions" | the table, routing modes, the model-switch advice |
| Reserved commands | the three commands, one line each | the role-examples table (the "quick start" card `oomm-init` shows) |
| Understanding a request | the routing table, the out-of-phase rule | — |
| The process | work item, tier, phase/skill table | — |
| Moving work along | never edit by hand; `find`, `status`, `related`, `new`, `advance`, `reset`, STOP | reports, `retier`, `import`, the list of other commands |
| Approvals | the rule, in four lines (wait, approve --quote, never without their words, `--by/--via`) | PR comments, `approvals_via_pr` |
| Expedite, After merge, Tracker | one line each, with a pointer | the full text |
| Working as a team, Knowledge base, Rules | all, tightened | — |
| Enforcement | what is blocked and the "never work around" rule | the per-tool hook files, the CI providers, the always-editable list |

The skills refer to AGENTS.md sections: *Models* (7), *After merge* (5), *Subagents* (3),
*Approvals* (2), *Expedite* (1), *out-of-phase* (1), and the *quick start* card in `oomm-init`. Each of
these is updated to point at wherever that section now lives.

**Tests:**
- `tests/install.sh` checks that PROCESS.md is installed and upgraded.
- A new check fails if `template/AGENTS.md` grows past 2,300 words, so it doesn't creep back.
- Existing checks: `related.sh` AC-12 (AGENTS.md lists `oomm.sh related`), and the install and init
  greps.
- The routing evals are unaffected: they read the hook, not AGENTS.md.

## Order and release
One branch and one PR: engine fixes, then the evals, then AGENTS.md. Then `tools sync`, and
`tests/run-all.sh` must be green. The root copy of this repository is updated in the same PR by
`install.sh . --upgrade --no-init` (as in 2026-12-09-upgrade-root-oomm), so this repository uses the
fix and the shorter AGENTS.md immediately. After merge: a trivial release PR bumps to 1.2.8, with no
tag and no npm publish until asked.

## Rollout and rollback
For projects, these changes come with `oomm.sh upgrade`. The upgrade notes in CHANGELOG cover:
- `approve release` now asks for the code to be committed first;
- AGENTS.md is shorter, and the rest is in `.oomm/PROCESS.md`.

**Rollback:** revert the PR.

## Knowledge base impact
- `docs/known-issues/pr-check-done-items.md`: describe the hook and the no-release-gate behaviour, and
  record the fix.
- `docs/improvements/routing-evals-enabled-tiers.md`: set to done, with an Outcome section.
- `SETUP.md`: describe the approve-release rule and PROCESS.md, wherever it describes AGENTS.md.
- `CHANGELOG.md`: add Unreleased entries.
