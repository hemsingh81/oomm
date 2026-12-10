---
id: 2026-12-10-related-flake
title: related speed test fails now and then with could not parse HEAD
tier: bug   # one of the tiers enabled in .oomm/config.json
branch: bug/2026-12-10-related-flake
phase: requirement   # one of the tier's phases, or done
parent: none   # the initiative this belongs to, if any
ticket: none   # its Jira / GitHub / Azure Boards ticket; set by oomm.sh new --ticket, import or tracker link
requested_by: Hem Singh <hemsingh81@gmail.com>
owner: Hem Singh <hemsingh81@gmail.com>   # who is driving it now
waiting_on:    # who or what it is blocked on, e.g. "product-owner: approve spec"
created: 2026-12-10   # last activity = last row of log.md
# Approvals. Recorded by .oomm/oomm.sh approve, which checks the approver's role.
discovery_approved: false
discovery_approved_by:
spec_approved: false
spec_approved_by:
plan_approved: false
plan_approved_by:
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

# related speed test fails now and then with could not parse HEAD

## Context and decisions
<!-- Anything decided outside the documents (in chat, a meeting, Slack): what, who, when, why.
     If it isn't written here or in a document, the rest of the team doesn't know it. -->
| Date | Decision or context | Who | Source |
|------|---------------------|-----|--------|

## Handoff
<!-- Rewritten (not appended) whenever someone stops working on this item. The next person,
     or the next AI session, starts here. -->
- **State:** Created as a bug; phase requirement.
- **Next step:** An investigator is finding the root cause of `fatal: could not parse HEAD` in `tests/related.sh:101-108`. Then write requirement.md (repro) and plan.md (proven cause and fix), and ask Hem to approve the plan.
- **Open questions:** none
- **Watch out for:** nothing yet

The history (phase changes, approvals with the approver's words, resets) is in `log.md`, written by
`oomm.sh`.
