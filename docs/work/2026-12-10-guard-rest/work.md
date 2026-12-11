---
id: 2026-12-10-guard-rest
title: Shell guard: remaining gaps (git rm/clean/reset/mv, pathspec-from-file, tracked ignored files, Kelvin, U+0001, braces, sed redirects)
tier: bug   # one of the tiers enabled in .oomm/config.json
branch: bug/2026-12-10-guard-rest
phase: release   # one of the tier's phases, or done
parent: none   # the initiative this belongs to, if any
ticket: none   # its Jira / GitHub / Azure Boards ticket; set by oomm.sh new --ticket, import or tracker link
requested_by: Hem Singh <hemsingh81@gmail.com>
owner: Hem Singh <hemsingh81@gmail.com>   # who is driving it now
waiting_on: Hem Singh: approve release   # who or what it is blocked on, e.g. "product-owner: approve spec"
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

# Shell guard: remaining gaps (git rm/clean/reset/mv, pathspec-from-file, tracked ignored files, Kelvin, U+0001, braces, sed redirects)

## Context and decisions
<!-- Anything decided outside the documents (in chat, a meeting, Slack): what, who, when, why.
     If it isn't written here or in a document, the rest of the team doesn't know it. -->
| Date | Decision or context | Who | Source |
|------|---------------------|-----|--------|
| 2026-12-10 | Fix the remaining items of the shell guard known issue ("fix the remaining shell guard known issues"). Scope: "Fixable + block the rest": fix 11, 13, 14, 16, 17, 18 and 19, and also refuse the forms the guard can't see (5, and 9 and 12 likewise) outright in every phase, accepting that some legitimate commands are blocked. Item 10 stays as decided on 2026-12-10 unless the plan argues otherwise. | Hem Singh | chat |
| 2026-12-10 | Item 11: parse the path operands of `git rm`, `git clean`, `git reset --hard` and `git mv` like checkout/restore; `git clean` and `git reset --hard` with no paths count as the whole repository (code) ("Parse their paths"). | Hem Singh | chat |
| 2026-12-10 | Plan questions Q1–Q9: all recommendations accepted ("Accept all (Recommended)"). Functions, aliases and `source` count as a `cd`; every `eval` is refused; item 10 narrowed to refuse `.`, `..`, `docs`, `work` or an item id after a `cd`; unreadable patches and big brace lists holding `/` or `..` are refused; fix G1 and G5 here; record G2–G4, G6 and G7 as known issues; `reset --merge`/`--keep` are judged like `--hard`; readable zsh syntax is judged as a glob; the edit guard's Kelvin gap is fixed too. | Hem Singh | chat |
| 2026-12-11 | Implementation: the implementing subagent stopped partway on an API billing error (HTTP 403). Its uncommitted code and tests (e2e 567/0) were finished here: docs, the five new known issues (G2, G3, G4, G6, G7) and moved line references. `--pathspec-from-file` is judged as the repository folder (code), not by reading the list. The edit guard's Kelvin fix comes through the shared `is_workmd`/`kfold` in `lib.sh`, so `guard-edit.sh` itself is unchanged. | Claude (AI) | implementation |

## Handoff
<!-- Rewritten (not appended) whenever someone stops working on this item. The next person,
     or the next AI session, starts here. -->
- **State:** Phase release since 2026-12-11. Last: QA pass.
- **Next step:** Hem approves the release; commit, push, mark PR #33 ready, merge once CI is green and Hem says yes. Record QA's two observations (the 1,000-path cap's wrong block; `nohup`/`xargs rm`) as known issues if Hem wants.
- **Open questions:** none
- **Watch out for:** shellcheck isn't installed locally: only CI checks it. Directives must sit before a whole command (SC1124).

The history (phase changes, approvals with the approver's words, resets) is in `log.md`, written by
`oomm.sh`.
