---
id: 2026-12-09-done-items-evals-agents
title: Done items in the commit hook, evals independent of tiers, shorter AGENTS.md
tier: bug   # one of the tiers enabled in .oomm/config.json
branch: fix/2026-12-09-done-items-evals-agents
phase: qa   # one of the tier's phases, or done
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
plan_approved: true
plan_approved_by: Hem Singh <hemsingh81@gmail.com> on 2026-12-09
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
- **State:** Phase qa since 2026-12-09. Last: Review approved (review.md), 11 findings fixed; full suite green (e2e 217, tools 120, ci 106, install 62, init 42, reports 43, related 37, tracker 89, demo 13, evals 165+165).
- **Next step:** QA subagent verifies the requirement against the code; record qa.md; then release.md, commit everything, and ask for the release approval.
- **Open questions:** none (the reversal in plan part 1.3 was approved with the plan).
- **Watch out for:** nothing yet

The history (phase changes, approvals with the approver's words, resets) is in `log.md`, written by
`oomm.sh`.
