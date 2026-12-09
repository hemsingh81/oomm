---
id: 2026-12-09-guard-cd-paths
title: Shell guard ignores cd when resolving the files a command writes
tier: bug   # one of the tiers enabled in .oomm/config.json
branch: bug/2026-12-09-guard-cd-paths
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

# Shell guard ignores cd when resolving the files a command writes

## Context and decisions
<!-- Anything decided outside the documents (in chat, a meeting, Slack): what, who, when, why.
     If it isn't written here or in a document, the rest of the team doesn't know it. -->
| Date | Decision or context | Who | Source |
|------|---------------------|-----|--------|
| 2026-12-09 | Fix the known issue "shell guard resolves relative paths without the command's earlier cd" next ("Yes, fix it"). | Hem Singh | chat |

## Handoff
<!-- Rewritten (not appended) whenever someone stops working on this item. The next person,
     or the next AI session, starts here. -->
- **State:** In review, round 4. Rounds 1–3 found gaps (keyword blocks, ||/&/pipes, cds after other commands, git checkout, redirects on the cd itself); all fixed. e2e 252/0 on bash 5 and 3.2. Pre-existing guard gaps logged as a known issue.
- **Next step:** Fourth review; record review.md (all rounds); then QA (qa subagent, records the e2e count test-strategy.md cites), then release approval.
- **Open questions:** none
- **Watch out for:** nothing yet

The history (phase changes, approvals with the approver's words, resets) is in `log.md`, written by
`oomm.sh`.
