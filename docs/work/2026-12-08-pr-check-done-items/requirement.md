# Requirement: PR check fails a branch whose work item is done

## Bug
Found while dogfooding (PR #17, 2026-12-08); see `docs/known-issues/pr-check-done-items.md`.

**Steps:** feature item on its branch; release approved; retro written and the item advanced to `done`;
pull request still open. **Expected:** the Oomm PR check passes (all gates approved, code unchanged since
the release approval). **Actual:** it fails: "Code changed without the approvals the process needs ...
No active work item for branch '<branch>'".

**Who is hit:** every tier whose last phase (retro) comes right after release, as in the Lightweight
preset, when the team closes the item before merging.

**Reproduced:** PR #17 failed this way; passed after `oomm.sh reset <id> retro`.
