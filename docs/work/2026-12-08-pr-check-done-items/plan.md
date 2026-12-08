# Plan: PR check fails a branch whose work item is done

## Root cause
`template/.oomm/ci/oomm-pr-status.sh:58-66` checks every changed file with `edit_allowed`
(`template/.oomm/lib.sh:426`), which uses `work_items` - active items only (`lib.sh:334` skips phase
`done`). The release section above (`oomm-pr-status.sh:30-52`) already reads `work_items all`, so a done
item's release approval and code freeze are checked, but the per-file check then finds "no active work
item" and fails.

## Approach
In `oomm-pr-status.sh`, skip the per-file check when the branch has **no active item** and **every**
item on it is done **with an approved release** (its tier includes the release gate and
`release_approved: true`). Their code freeze is already enforced by the release section ("code changed
after its release was approved"), so nothing is let through unchecked.

Done items without a release gate (e.g. a trivial item, or a preset with release off) keep today's
behaviour: there is no later approval guarding them, so code on such a branch still needs an active item.

`edit_allowed` is unchanged: locally, a done item must still not open code for editing.

### Alternatives considered
- Make `edit_allowed` accept done items: would let assistants edit code under a finished item. Rejected.
- Accept any done item: lets code added after a trivial item closed merge unchecked. Rejected.

## Interfaces and contracts
No new options. The PR comment gains no new section; it passes as for an active, release-approved item.

## Tests (`tests/ci.sh`, release-gate block)
1. Release approved, item then closed (`phase: done`): check passes, no "Code changed without".
2. Same, plus a code change after the approval: still fails with "code changed after its release was
   approved".
3. Done trivial item (no release gate) with code: still fails (unchanged behaviour).

## Security and privacy
The change only relaxes a check when the release freeze check covers the same files; tests 2 and 3 pin
that.

## Rollout and rollback
Next release. This repository's own PR check uses its root `.oomm` (1.2.6), so it benefits only after
the root is upgraded; until then the known-issue workaround applies. Rollback: revert the commit.

## Knowledge base impact
- `docs/known-issues/pr-check-done-items.md`: status fixed, link this item.
- CHANGELOG Unreleased: one line.

## Approval
Recorded by `oomm.sh approve`, not here.
