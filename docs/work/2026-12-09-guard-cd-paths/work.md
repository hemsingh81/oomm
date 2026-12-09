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
| 2026-12-09 | After four review rounds each found new bypasses in following `cd`, chose "Never follow cd": any cd makes relative write targets "could be any file". Plan revised (revision 2) and needs approval again. | Hem Singh | chat |
| 2026-12-09 | The `related` speed-test failures (`could not parse HEAD`) also happen on main (2 of 6 back-to-back runs): pre-existing, not caused by this item; to be logged separately. | Claude (AI) | test runs |

## Handoff
<!-- Rewritten (not appended) whenever someone stops working on this item. The next person,
     or the next AI session, starts here. -->
- **State:** In review. Rounds 6 and 7 approved revision 2; round 7's should-fixes are done (a cd to the folder the command runs in doesn't count; own block message; plan items 6–9). e2e 263/0 on bash 5 and 3.2. review.md records rounds 1–7.
- **Next step:** Round 8 (final check of the round 7 changes), then QA (qa subagent; it writes qa.md with the e2e count test-strategy.md cites), then release approval. Tell Hem about plan item 7 (the no-op cd exception) at the release approval.
- **Open questions:** none
- **Watch out for:** nothing yet

The history (phase changes, approvals with the approver's words, resets) is in `log.md`, written by
`oomm.sh`.
