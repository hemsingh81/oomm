---
id: 2026-12-09-upgrade-root-oomm
title: Upgrade this repository's own Oomm to 1.2.7
tier: tech   # one of the tiers enabled in .oomm/config.json
branch: tech/2026-12-09-upgrade-root-oomm
phase: release   # one of the tier's phases, or done
parent: none   # the initiative this belongs to, if any
ticket: none   # its Jira / GitHub / Azure Boards ticket; set by oomm.sh new --ticket, import or tracker link
requested_by: Hem Singh <hemsingh81@gmail.com>
owner: Hem Singh <hemsingh81@gmail.com>   # who is driving it now
waiting_on: tech-lead: approve release   # who or what it is blocked on, e.g. "product-owner: approve spec"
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

# Upgrade this repository's own Oomm to 1.2.7

## Context and decisions
<!-- Anything decided outside the documents (in chat, a meeting, Slack): what, who, when, why.
     If it isn't written here or in a document, the rest of the team doesn't know it. -->
| Date | Decision or context | Who | Source |
|------|---------------------|-----|--------|
| 2026-12-09 | After the 1.2.7 release PR, upgrade the root .oomm, then the demo ("do 4, then 1 and 2, and then 3"). | Hem Singh | chat |
| 2026-12-09 | Plan and requirement corrected after approval, wording only (no change to the approach): this PR's `pr-status` stays red (the workflow runs main's 1.2.6 script); the pre-commit hook still refuses code on a branch whose items are all done (not fixed in 1.2.7). Review findings 1-2. | Claude (AI) | review |
| 2026-12-09 | `oomm.sh kb new` regenerated stale register indexes (`docs/*/README.md`); kept, content verified. Improvement page renamed `routing-evals-enabled-tiers.md`. Review findings 3, 5. | Claude (AI) | review |
| 2026-12-09 | "merge PR 23 once checks pass": merge the 1.2.7 release PR when its required test jobs pass. | Hem Singh | chat |

## Handoff
<!-- Rewritten (not appended) whenever someone stops working on this item. The next person,
     or the next AI session, starts here. -->
- **State:** Phase release since 2026-12-09. Last: Review approved (review.md); findings fixed.
- **Next step:** Once PR 23 merges, open this PR; tech lead approves the release (release.md); merge with Hem's yes; check the next PR's pr-status passes.
- **Open questions:** none
- **Watch out for:** this PR's pr-status stays red (runs main's 1.2.6 script). The pre-commit hook still refuses code once all items are done: commit code before the release approval.

The history (phase changes, approvals with the approver's words, resets) is in `log.md`, written by
`oomm.sh`.
