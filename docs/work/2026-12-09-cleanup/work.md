---
id: 2026-12-09-cleanup
title: Clean-up: demo heading, oomm-init parts, version examples, closed register entries
tier: trivial   # one of the tiers enabled in .oomm/config.json
branch: chore/2026-12-09-cleanup
phase: implement   # one of the tier's phases, or done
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

# Clean-up: demo heading, oomm-init parts, version examples, closed register entries

## Context and decisions
<!-- Anything decided outside the documents (in chat, a meeting, Slack): what, who, when, why.
     If it isn't written here or in a document, the rest of the team doesn't know it. -->
| Date | Decision or context | Who | Source |
|------|---------------------|-----|--------|
| 2026-12-09 | Clean up after a read-only audit (no dead functions, unused files or extra branches found). Chosen: small fixes, delete untracked .DS_Store files, prune the closed register entries, and fill the root docs in a separate item. | Hem Singh | chat |
| 2026-12-09 | Pruned the 5 done improvements and the fixed known issue `pr-check-done-items`. Work items that mention them keep the names as history; the pages stay in git history. | Hem Singh | chat |
| 2026-12-09 | v1.2.7 was never tagged or published; the CHANGELOG now says its changes ship in v1.2.8 (tagging it after 1.2.8 would move npm's latest back). | Claude (AI) | chat |

## Handoff
<!-- Rewritten (not appended) whenever someone stops working on this item. The next person,
     or the next AI session, starts here. -->
- **State:** Fixes made; demo 14/0, install 62/0, tools 120/0.
- **Next step:** Commit; review (reviewer subagent); close; PR; merge with Hem's yes; then rebuild the demo's heading and fill the root docs.
- **Open questions:** none
- **Watch out for:** nothing yet

The history (phase changes, approvals with the approver's words, resets) is in `log.md`, written by
`oomm.sh`.
