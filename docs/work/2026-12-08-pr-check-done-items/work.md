---
id: 2026-12-08-pr-check-done-items
title: PR check fails a branch whose work item is done
tier: bug   # one of the tiers enabled in .oomm/config.json
branch: fix/2026-12-08-pr-check-done-items
phase: release   # one of the tier's phases, or done
parent: none   # the initiative this belongs to, if any
ticket: none   # its Jira / GitHub / Azure Boards ticket; set by oomm.sh new --ticket, import or tracker link
requested_by: Hem Singh <hemsingh81@gmail.com>
owner: Hem Singh <hemsingh81@gmail.com>   # who is driving it now
waiting_on: approver: approve release   # who or what it is blocked on, e.g. "product-owner: approve spec"
created: 2026-12-08   # last activity = last row of log.md
# Approvals. Recorded by .oomm/oomm.sh approve, which checks the approver's role.
discovery_approved: false
discovery_approved_by:
spec_approved: false
spec_approved_by:
plan_approved: true
plan_approved_by: Hem Singh <hemsingh81@gmail.com> on 2026-12-08
breakdown_approved: false
breakdown_approved_by:
impl_plan_approved: false
impl_plan_approved_by:
qa_approved: false
qa_approved_by:
release_approved: false
release_approved_by:
# Emergency only (oomm.sh expedite): approvals before implement were deferred and must be confirmed.
expedited: false
expedite_confirmed_by:
---

# PR check fails a branch whose work item is done

## Context and decisions
<!-- Anything decided outside the documents (in chat, a meeting, Slack): what, who, when, why.
     If it isn't written here or in a document, the rest of the team doesn't know it. -->
| Date | Decision or context | Who | Source |
|------|---------------------|-----|--------|
| 2026-12-08 | Fix next, after #17 merged (known issue pr-check-done-items). | Hem Singh | chat |

## Handoff
<!-- Rewritten (not appended) whenever someone stops working on this item. The next person,
     or the next AI session, starts here. -->
- **State:** Phase release since 2026-12-08. Last: QA passed (qa.md).
- **Next step:** Wait for CI and the release approval; merge; then close the item on main (bug tier has no retro).
- **Open questions:** none
- **Watch out for:** this repository's own PR check runs the root .oomm (1.2.6), which still has this bug: merge before advancing to done.

The history (phase changes, approvals with the approver's words, resets) is in `log.md`, written by
`oomm.sh`.
