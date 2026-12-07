---
id: 2026-12-07-related-context
title: Related context for a work item (oomm.sh related)
tier: feature   # one of the tiers enabled in .oomm/config.json
branch: feature/2026-12-07-related-context
phase: retro   # one of the tier's phases, or done
parent: none   # the initiative this belongs to, if any
ticket: none   # its Jira / GitHub / Azure Boards ticket; set by oomm.sh new --ticket, import or tracker link
requested_by: Hem Singh <hemsingh81@gmail.com>
owner: Hem Singh <hemsingh81@gmail.com>   # who is driving it now
waiting_on:    # who or what it is blocked on, e.g. "product-owner: approve spec"
created: 2026-12-07   # last activity = last row of log.md
# Approvals. Recorded by .oomm/oomm.sh approve, which checks the approver's role.
discovery_approved: false
discovery_approved_by:
spec_approved: true
spec_approved_by: Hem Singh <hemsingh81@gmail.com> on 2026-12-07
plan_approved: true
plan_approved_by: Hem Singh <hemsingh81@gmail.com> on 2026-12-07
breakdown_approved: false
breakdown_approved_by:
impl_plan_approved: false
impl_plan_approved_by:
qa_approved: false
qa_approved_by:
release_approved: true
release_approved_by: Hem Singh <hemsingh81@gmail.com> on 2026-12-08
# Emergency only (oomm.sh expedite): approvals before implement were deferred and must be confirmed.
expedited: false
expedite_confirmed_by:
---

# Related context for a work item (oomm.sh related)

## Context and decisions
<!-- Anything decided outside the documents (in chat, a meeting, Slack): what, who, when, why.
     If it isn't written here or in a document, the rest of the team doesn't know it. -->
| Date | Decision or context | Who | Source |
|------|---------------------|-----|--------|
| 2026-12-07 | Chosen first from the roadmap review: list related docs pages and past items by shared files; no embeddings, no MCP. | Hem Singh | chat |
| 2026-12-07 | The requirement-to-spec log row reads "--help": `oomm.sh advance <id> --help` took the flag as the note (dogfooding finding, logged in docs/improvements/). | Claude (AI) | dogfooding |

## Handoff
<!-- Rewritten (not appended) whenever someone stops working on this item. The next person,
     or the next AI session, starts here. -->
- **State:** Reopened at retro on 2026-12-08: Closed before merge; the PR check treats a done item's branch as having no work item (known issue pr-check-done-items). Close again after merge..
- **Next step:** Retro is written. Merge PR #17 once CI is green, then on main: `oomm.sh advance 2026-12-07-related-context "Merged"` to close it.
- **Open questions:** none
- **Watch out for:** the root .oomm is v1.2.6 (date-only log rows); edit template/, not the root copy.

The history (phase changes, approvals with the approver's words, resets) is in `log.md`, written by
`oomm.sh`.
