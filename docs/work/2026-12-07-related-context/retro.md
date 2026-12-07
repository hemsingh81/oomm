# Retro: Related context for a work item

## Outcome
`oomm.sh related <id>` shipped as planned: AC-1..AC-12 pass, under 2 s with 200 items, 0.24 s on this
repository. First change made through Oomm's own process here (dogfooding).

## What went well
- The gates held: code stayed locked until the plan was approved, the guard pushed work-item edits to
  the edit tool, and the PR check blocked the merge until the release was approved.
- The independent reviewer found three real gaps (merge-commit history, items on the default branch,
  `path:line` in plans) that the author's tests missed.
- On real data the command surfaced the right page (the engine-flags improvement for a change to oomm.sh).

## What didn't
- `oomm.sh advance <id> --help` wrote "--help" as a permanent log note.
- The author used `oomm.sh waiting` (the command is `wait`) twice; the calls failed silently in scripts,
  and a test added in #15 passed by accident for the same reason.
- shellcheck isn't installed locally, so an SC2034 warning was only caught by CI.
- The prompt hook misrouted twice: "what are we trying to fix" as a defect, and a subagent's report as an
  approval (it was not recorded as one).
- Working on this repository, Claude Code lists every skill twice (root and `template/` copies).
- QA was done by the author against named tests, not by the qa subagent (to save tokens).

## Postmortem (hotfix only; blameless)
n/a

## Process changes
- docs/improvements/engine-flags-as-notes.md: refuse unknown `--flags` as notes; `--help` per command.
- docs/improvements/routing-misreads.md: "fix" in a question and subagent reports misrouted.
- docs/improvements/template-skills-shadowing.md: nested template/.claude/skills duplicate skills here.
- Contributors: install shellcheck locally (CONTRIBUTING already says CI requires it).
