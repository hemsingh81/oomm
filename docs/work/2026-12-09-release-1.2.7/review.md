# Review: Release 1.2.7

Reviewer: `reviewer` subagent (independent), against `main`, 2026-12-09.

**Verdict: approve.** No blockers; two wording nits, both fixed.

## Checked
- Diff: CHANGELOG `## Unreleased` → `## v1.2.7 (2026-12-09)`, `package.json` and `template/.oomm/VERSION`
  1.2.6 → 1.2.7; same shape as Release v1.2.6 (8ff998c).
- `install.sh` upgrade reads changelog sections by `## v<old> `: the new heading keeps that format;
  `tests/install.sh` checks package.json and VERSION agree (pass).
- No other 1.2.6 left except the root `.oomm/VERSION`, upgraded next (Context and decisions).
- Changelog covers everything merged since v1.2.6 (#14, #15, #17, #19, #20, #22); #16 and #21 are internal.
- `oomm.sh drift main`: no documentation drift.
- Full suite (`bash tests/run-all.sh`, exit 0): e2e 217, tools 119, ci 96, install 59, init 42, reports 43,
  related 37, tracker 89, demo 13, routing evals 165; all passed. Shellcheck not installed locally; CI runs it.

## Findings
| # | Severity | Finding | Resolution |
|---|----------|---------|------------|
| 1 | nit | Changelog omits that an option given without its value now fails instead of hanging (55ebb1d). | Fixed: added to "Options are not notes". |
| 2 | nit | "`new` refuses an option where the title goes" is narrower than the change (id, tier, title or an option's value). | Fixed: reworded. |

## Note
A first local suite run, concurrent with the reviewer's own run, had `related` fail 2 checks after git
reported "could not parse HEAD" in its temporary repository; rerun alone it passed 37/37, as did the
reviewer's run. Nothing in this change touches that code.
