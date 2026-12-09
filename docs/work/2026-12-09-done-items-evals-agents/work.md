---
id: 2026-12-09-done-items-evals-agents
title: Done items in the commit hook, evals independent of tiers, shorter AGENTS.md
tier: bug   # one of the tiers enabled in .oomm/config.json
branch: fix/2026-12-09-done-items-evals-agents
phase: plan   # one of the tier's phases, or done
parent: none   # the initiative this belongs to, if any
ticket: none   # its Jira / GitHub / Azure Boards ticket; set by oomm.sh new --ticket, import or tracker link
requested_by: Hem Singh <hemsingh81@gmail.com>
owner: Hem Singh <hemsingh81@gmail.com>   # who is driving it now
waiting_on: tech-lead: approve plan   # who or what it is blocked on, e.g. "product-owner: approve spec"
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

# Done items in the commit hook, evals independent of tiers, shorter AGENTS.md

## Context and decisions
<!-- Anything decided outside the documents (in chat, a meeting, Slack): what, who, when, why.
     If it isn't written here or in a document, the rest of the team doesn't know it. -->
| Date | Decision or context | Who | Source |
|------|---------------------|-----|--------|
| 2026-12-09 | Fix the commit hook for done items and the routing evals' tier dependence together, as 1.2.8 ("do 2 and 3 together as 1.2.8"). | Hem Singh | chat |
| 2026-12-09 | Include the AGENTS.md trim in the same plan ("include Agent.md trim also in this plan"). | Hem Singh | chat |

## Handoff
<!-- Rewritten (not appended) whenever someone stops working on this item. The next person,
     or the next AI session, starts here. -->
- **State:** Phase plan since 2026-12-09. Last: Requirement written; plan.md drafted.
- **Next step:** Tech lead approves plan.md; then implement the three parts with tests, root upgrade in the same PR, then the 1.2.8 release PR (no tag).
- **Open questions:** plan.md part 1.3 reverses the earlier decision that done trivial/test items fail the PR check: confirm with the plan approval.
- **Watch out for:** nothing yet

The history (phase changes, approvals with the approver's words, resets) is in `log.md`, written by
`oomm.sh`.
