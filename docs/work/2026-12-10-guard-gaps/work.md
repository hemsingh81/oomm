---
id: 2026-12-10-guard-gaps
title: Shell guard misses the clobber redirect, home and symlinked paths, and work items replaced through folders
tier: bug   # one of the tiers enabled in .oomm/config.json
branch: bug/2026-12-10-guard-gaps
phase: release   # one of the tier's phases, or done
parent: none   # the initiative this belongs to, if any
ticket: none   # its Jira / GitHub / Azure Boards ticket; set by oomm.sh new --ticket, import or tracker link
requested_by: Hem Singh <hemsingh81@gmail.com>
owner: Hem Singh <hemsingh81@gmail.com>   # who is driving it now
waiting_on: Hem Singh: approve release (again, after the shellcheck reset), once PR 31 CI is green   # who or what it is blocked on, e.g. "product-owner: approve spec"
created: 2026-12-10   # last activity = last row of log.md
# Approvals. Recorded by .oomm/oomm.sh approve, which checks the approver's role.
discovery_approved: false
discovery_approved_by:
spec_approved: false
spec_approved_by:
plan_approved: true
plan_approved_by: Hem Singh <hemsingh81@gmail.com> on 2026-12-10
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

# Shell guard misses the clobber redirect, home and symlinked paths, and work items replaced through folders

## Context and decisions
<!-- Anything decided outside the documents (in chat, a meeting, Slack): what, who, when, why.
     If it isn't written here or in a document, the rest of the team doesn't know it. -->
| Date | Decision or context | Who | Source |
|------|---------------------|-----|--------|
| 2026-12-10 | Fix the open known issues one item each ("work on known iusses first and fix them"); this item covers the guard known issue's items 1–4 and 6–8; item 5 (a cd hidden in eval or built by expansion) stays a known issue. | Hem Singh | chat |
| 2026-12-10 | Plan questions: fix the edit guard too ("Yes, same item"); include the extra forms found in the same code ("Include them"); after a cd refuse relative targets that could be a work.md ("Refuse it"); refuse removing or moving a work item folder in every phase ("Yes, refuse"). | Hem Singh | chat |
| 2026-12-10 | Implementation departures from plan.md: (1) a `git checkout` operand that names a branch existing only on a remote (`refs/remotes/*/<name>`) counts as a branch, since git creates it from there (else a new wrong block); (2) the after-a-cd `work.md` message is reworded; (3) helpers added at the end of `lib.sh` so existing line references don't move. To be raised with Hem at the release approval. | Claude (AI) | implementation |

## Handoff
<!-- Rewritten (not appended) whenever someone stops working on this item. The next person,
     or the next AI session, starts here. -->
- **State:** Phase release since 2026-12-10. Last: QA re-run after round 6: e2e 391/0; verdict stands.
- **Next step:** When PR #31 CI is green on 5e75364 or later, Hem approves the release again (`oomm.sh approve 2026-12-10-guard-gaps release --quote …`), commit, then merge PR #31 (Hem said "Yes, merge it" before the reset).
- **Open questions:** none
- **Watch out for:** shellcheck isn't installed locally: only CI confirms the directives silence all 6 warnings.

The history (phase changes, approvals with the approver's words, resets) is in `log.md`, written by
`oomm.sh`.
