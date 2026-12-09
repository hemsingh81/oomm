---
id: 2026-12-09-release-1.2.8
title: Release 1.2.8
tier: trivial   # one of the tiers enabled in .oomm/config.json
branch: chore/2026-12-09-release-1.2.8
phase: review   # one of the tier's phases, or done
parent: none   # the initiative this belongs to, if any
ticket: none   # its Jira / GitHub / Azure Boards ticket; set by oomm.sh new --ticket, import or tracker link
requested_by: Hem Singh <hemsingh81@gmail.com>
owner: Hem Singh <hemsingh81@gmail.com>   # who is driving it now
waiting_on:    # who or what it is blocked on, e.g. "product-owner: approve spec"
created: 2026-12-09   # last activity = last row of log.md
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

# Release 1.2.8

## Context and decisions
<!-- Anything decided outside the documents (in chat, a meeting, Slack): what, who, when, why.
     If it isn't written here or in a document, the rest of the team doesn't know it. -->
| Date | Decision or context | Who | Source |
|------|---------------------|-----|--------|
| 2026-12-09 | 1.2.8 = the done-items fix, routing evals and AGENTS.md trim (PR 25), released like 1.2.7: CHANGELOG heading, package.json, template/.oomm/VERSION (and the root .oomm/VERSION); no tag or npm publish until asked. | Hem Singh | chat |

## Handoff
<!-- Rewritten (not appended) whenever someone stops working on this item. The next person,
     or the next AI session, starts here. -->
- **State:** Phase review since 2026-12-09. Last: Version bumped to 1.2.8 (CHANGELOG, package.json, template and root VERSION); install 62/0, e2e 217/0.
- **Next step:** Reviewer subagent reviews; record review.md; close the item; open the PR; merge with Hem's yes.
- **Open questions:** none
- **Watch out for:** nothing yet

The history (phase changes, approvals with the approver's words, resets) is in `log.md`, written by
`oomm.sh`.
