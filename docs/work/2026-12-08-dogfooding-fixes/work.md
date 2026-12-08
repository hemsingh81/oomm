---
id: 2026-12-08-dogfooding-fixes
title: Dogfooding fixes: flags as notes, routing misreads, title and , duplicate skills
tier: bug   # one of the tiers enabled in .oomm/config.json
branch: fix/2026-12-08-dogfooding-fixes
phase: release   # one of the tier's phases, or done
parent: none   # the initiative this belongs to, if any
ticket: none   # its Jira / GitHub / Azure Boards ticket; set by oomm.sh new --ticket, import or tracker link
requested_by: Hem Singh <hemsingh81@gmail.com>
owner: Hem Singh <hemsingh81@gmail.com>   # who is driving it now
waiting_on: tech-lead: approve release (again, after the commit)   # who or what it is blocked on, e.g. "product-owner: approve spec"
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

# Dogfooding fixes: flags as notes, routing misreads, title and #, duplicate skills

## Context and decisions
<!-- Anything decided outside the documents (in chat, a meeting, Slack): what, who, when, why.
     If it isn't written here or in a document, the rest of the team doesn't know it. -->
| Date | Decision or context | Who | Source |
|------|---------------------|-----|--------|
| 2026-12-08 | Fix the four dogfooding findings (pending items 4-7) together, before releasing 1.2.7. | Hem Singh | chat |
| 2026-12-08 | "so tell me why the build fails" stays a bug hint (the existing rule: failure words inside a question), not a question as plan.md says. Review finding 6. | Claude (AI) | review |
| 2026-12-08 | Options given without a value (`--to`, `--parent`…) now fail instead of looping, in every engine script: review finding 2, same improvement as flags-as-notes. | Claude (AI) | review |

## Handoff
<!-- Rewritten (not appended) whenever someone stops working on this item. The next person,
     or the next AI session, starts here. -->
- **State:** Reopened at release on 2026-12-08: Reopened to commit: the root 1.2.6 pre-commit hook blocks code on a branch whose item is done..
- **Next step:** Tech lead approves the release again (code committed in 55ebb1d, unchanged since the first approval); commit that record, then merge once the required test jobs pass.
- **Open questions:** none
- **Watch out for:** this repository's PR check runs the root .oomm (1.2.6): approving the release closes the item and that old check fails a done item (fixed in template/, not yet in the root copy).

The history (phase changes, approvals with the approver's words, resets) is in `log.md`, written by
`oomm.sh`.
