---
id: 2026-12-10-related-flake
title: related speed test fails now and then with could not parse HEAD
tier: bug   # one of the tiers enabled in .oomm/config.json
branch: bug/2026-12-10-related-flake
phase: implement   # one of the tier's phases, or done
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

# related speed test fails now and then with could not parse HEAD

## Context and decisions
<!-- Anything decided outside the documents (in chat, a meeting, Slack): what, who, when, why.
     If it isn't written here or in a document, the rest of the team doesn't know it. -->
| Date | Decision or context | Who | Source |
|------|---------------------|-----|--------|
| 2026-12-10 | Proof under load (8 parallel `tests/related.sh` per round, git 2.54.0). Before (HEAD aded3ef tests): round 1 0/8 failed, round 2 1/8 failed, with 65× `fatal: unable to read tree …` and both speed checks failing. After (`maintenance.auto=false`): 3 rounds, 0/24 failed, 0 runs with git errors. The investigator's forced repro (`geometric-repack.auto=-1`): 4/6 runs with git errors before, 0/6 after. | Claude (AI) | implementation |

## Handoff
<!-- Rewritten (not appended) whenever someone stops working on this item. The next person,
     or the next AI session, starts here. -->
- **State:** Phase implement since 2026-12-10. Last: Approved by Hem Singh <hemsingh81@gmail.com>: "Approve the plan".
- **Next step:** Fix and docs written (`tests/lib.sh:14-16`, check in `tests/related.sh`, related.sh 38/0). Record the parallel before/after proof, commit, then review (reviewer subagent), QA, and release approval.
- **Open questions:** none
- **Watch out for:** The cause is git's own background auto maintenance (geometric repack, git 2.54), not the engine. The investigator's repro script is in the session scratchpad (`repro.sh before|after`), which isn't kept.

The history (phase changes, approvals with the approver's words, resets) is in `log.md`, written by
`oomm.sh`.
