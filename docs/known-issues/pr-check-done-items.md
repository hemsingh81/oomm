---
id: pr-check-done-items
title: The PR check fails a branch whose work item is already done
severity: medium
status: fixed
owner: Hem Singh
created: 2026-12-08
found_in: v1.2.6 (dogfooding, PR #17)
work_item: docs/work/2026-12-08-pr-check-done-items/
sources: template/.oomm/ci/oomm-pr-status.sh, template/.oomm/lib.sh
---

# Known issue: The PR check fails a branch whose work item is already done

## Symptom
After the retro closes an item (phase `done`) and before its pull request merges, `pr-status` fails with
"Code changed without the approvals the process needs: No active work item for branch ...".

## Cause
`oomm-pr-status.sh` checks each changed file with `edit_allowed`, which only considers active items
(`work_items`, not `work_items all`). The release section above it already checks done items (release
approved, no code changed since), so the file check should accept a branch whose items are all done with an approved release (and no
path rule on their tier).

## Workaround
Merge before closing: if the item is already done, `oomm.sh reset <id> retro "<reason>"` (keeps the
release approval), merge, then `oomm.sh advance <id>` on the default branch.

## Fix
Fixed in `template/.oomm/ci/oomm-pr-status.sh` (work item 2026-12-08-pr-check-done-items); ships in
1.2.7. This repository's own copy was upgraded to 1.2.7 in work item 2026-12-09-upgrade-root-oomm,
so its PR check and pre-commit hook no longer need the workaround.

Original proposal:
In `oomm-pr-status.sh`, skip the per-file check when the branch has no active item but has done items
(their release freeze is checked already); add a `tests/ci.sh` case. Projects get it on upgrade; this
repository needs its root `.oomm` upgraded for its own PR check.
