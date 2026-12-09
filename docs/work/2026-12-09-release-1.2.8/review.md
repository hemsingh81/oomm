# Review: Release 1.2.8

Reviewer: `reviewer` subagent (independent), against `main`, 2026-12-09.

**Verdict: approve.** No blockers. Two nits, both fixed.

## Checked
- The diff changes four files:
  - the root and template `.oomm/VERSION`: 1.2.7 → 1.2.8;
  - `package.json`: 1.2.7 → 1.2.8;
  - CHANGELOG: `## Unreleased` → `## v1.2.8 (2026-12-09)`, and the Upgrade notes line is reworded.
- No version string was missed. The other mentions of 1.2.7 refer to the past and are correct.
- `tests/install.sh`: 62/0. It checks that VERSION, package.json and the changelog heading agree.
- The new Upgrade notes are accurate: `advance_once` refuses to close an item on its branch while code
  is uncommitted, and `approve … release` refuses too. The root and template engines are identical.
- `oomm.sh drift main`: no drift. `oomm.sh check`: consistent.

## Findings
| # | Severity | Finding | Resolution |
|---|----------|---------|------------|
| 1 | nit | The Upgrade notes line ran to 126 characters, longer than the file's usual wrapping. | Fixed: wrapped. |
| 2 | nit | The Upgrade notes reword wasn't in *Context and decisions*. | Recorded here: the reword matches the behaviour that ships (`approve` and `advance` both ask for committed code). |
