---
id: 2026-12-15-flag-changes-to-an-approved-document-made-without-
title: Flag changes to an approved document made without a reset
type: process             # tech-debt | idea | performance | security | ux | process
priority: medium          # high | medium | low
status: proposed          # proposed | accepted | in-progress | done | rejected
owner: Hem Singh <hemsingh81@gmail.com>
created: 2026-12-15
work_item:
sources:
  - template/.oomm/oomm.sh
  - template/.oomm/hooks
---

# Improvement: Flag changes to an approved document made without a reset

## Problem or opportunity
Once a phase document (`spec.md`, `plan.md`, `implementation-plan.md`, ...) is approved, the process says
any change to it goes through `oomm.sh reset <id> <phase> "<reason>"`. That reopens the item and clears
that approval and every later one (`cmd_reset`, `template/.oomm/oomm.sh:253`). Nothing enforces this,
though. `docs/` is always editable and no record is kept of what the document said when it was
approved. So an approved spec can be edited quietly and the code built against a version nobody signed
off. Only code is frozen, and only after the release approval. Raised in public feedback on the
project (a LinkedIn comment, 2026-12-14): "What happens when the spec changes mid branch?"

## Proposal
- When `approve` records a gate, also store a hash of the approved document (for example
  `spec_approved_sha` in `work.md`).
- `oomm.sh check`, the stop hook, the pre-commit hook and the PR check compare the current document
  with that hash. If they differ and no `reset` has happened since, report it: name the document, and
  tell the person to run `reset` or to restore the approved text.
- `reset` clears the stored hashes along with the approvals.
- Possible later step: let the approver see the diff since approval (`oomm.sh diff <id> <phase>`).
  Section-level approval is out of scope. Re-approving everything downstream stays the safe default.

## Value and cost
Makes "approved" mean the approved text, so audits and the approval quote match what was built. It
answers a question reviewers ask first. Roughly a medium change: the engine (`approve`, `reset`,
`check`), the PR check, tests in `tests/` and the approval docs in `.oomm/PROCESS.md` and
`docs/architecture/`.
