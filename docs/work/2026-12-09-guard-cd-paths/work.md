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
| 2026-12-09 | The `related` speed-test failures (`could not parse HEAD`) also happen on main (2 of 6 back-to-back runs): pre-existing, not caused by this item; logged as a known issue. | Claude (AI) | test runs |
| 2026-12-09 | Round 8 showed the round 7 "cd to the folder it runs in doesn't count" exception was bypassable. Hem chose "Drop the exception (Recommended)", keeping the clearer block message. Plan items 7–9 had been added after approval, so the plan is reopened for approval. | Hem Singh | chat |
| 2026-12-10 | Review rounds 9–10 made the guard stricter than plan item 3 says: after a `cd`, only `git checkout`'s first operand may be skipped as a branch (and only if no file or folder has that name); `git restore` operands always count; a `work.md` target is still refused in every phase. One looser detail: the value after `-s`/`--source` is skipped (with or without a `cd`), so `git checkout -s x` and `git restore -s x` are newly allowed; neither writes a file. Kept in the plan's spirit, recorded here instead of editing the approved plan; to be confirmed by Hem with the release approval. | Claude (AI) | review rounds 9–10 |
| 2026-12-10 | Correction: earlier records said e2e passed "on bash 5 and 3.2". This machine has only `/bin/bash` 3.2, so both runs were 3.2; bash 5 is covered by CI on the pull request. | Claude (AI) | round 10 review |

## Handoff
<!-- Rewritten (not appended) whenever someone stops working on this item. The next person,
     or the next AI session, starts here. -->
- **State:** In review. Rounds 10 and 11 approved; round 11's fixes are done (known issue items 6–7, message, bare work.md test, Context row, CHANGELOG wrap). e2e 275/0 on bash 3.2 (bash 5 only in CI). review.md records rounds 1–11.
- **Next step:** Round 12 (short check of the round 11 delta), then QA (qa subagent; qa.md records e2e 275, cited by test-strategy.md), then release approval (raise the plan-item-3 Context row with Hem).
- **Open questions:** none
- **Watch out for:** nothing yet

The history (phase changes, approvals with the approver's words, resets) is in `log.md`, written by
`oomm.sh`.
