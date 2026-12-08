# Requirement: Dogfooding fixes

Four problems found while using Oomm on its own repository (2026-12-07/08), logged in docs/improvements/:

1. **Flags taken as notes** (`engine-flags-as-notes.md`): `oomm.sh advance <id> --help` advanced the item
   and logged "--help." as its note; the log can't be corrected by hand.
2. **Routing misreads** (`routing-misreads.md`): "First tell me what we are trying to fix exactly ?" was
   routed as a defect; reports from subagents (delivered into the conversation) were routed as approvals
   three times. Nothing wrong was recorded, but the hints mislead.
3. **Small slips** (`engine-small-slips.md`): a new item's `# <title>` heading isn't filled in; "#17" in a
   log note is logged as "17".
4. **Skills listed twice** (`template-skills-shadowing.md`): working on this repository, Claude Code lists
   every Oomm skill twice (root and `template/` copies).

Expected: each behaves as described in plan.md, with tests or routing evals pinning it.
