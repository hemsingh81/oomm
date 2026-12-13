---
id: 2026-12-12-guard-runtime
title: Shell guard: run-time targets, bash -c, find -delete, git stash, quoted substitutions, << in arithmetic, nohup/xargs
tier: bug   # one of the tiers enabled in .oomm/config.json
branch: bug/2026-12-12-guard-runtime
phase: release   # one of the tier's phases, or done
parent: none   # the initiative this belongs to, if any
ticket: none   # its Jira / GitHub / Azure Boards ticket; set by oomm.sh new --ticket, import or tracker link
requested_by: Hem Singh <hemsingh81@gmail.com>
owner: Hem Singh <hemsingh81@gmail.com>   # who is driving it now
waiting_on: Hem Singh: approve release   # who or what it is blocked on, e.g. "product-owner: approve spec"
created: 2026-12-11   # last activity = last row of log.md
# Approvals. Recorded by .oomm/oomm.sh approve, which checks the approver's role.
discovery_approved: false
discovery_approved_by:
spec_approved: false
spec_approved_by:
plan_approved: true
plan_approved_by: Hem Singh <hemsingh81@gmail.com> on 2026-12-11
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

# Shell guard: run-time targets, bash -c, find -delete, git stash, quoted substitutions, << in arithmetic, nohup/xargs

## Context and decisions
<!-- Anything decided outside the documents (in chat, a meeting, Slack): what, who, when, why.
     If it isn't written here or in a document, the rest of the team doesn't know it. -->
| Date | Decision or context | Who | Source |
|------|---------------------|-----|--------|
| 2026-12-13 | Trap-action variables (R10-B2, R11-S2): keep the fixer's rule instead of "never known": a variable in a trap action counts only if set once, before the `trap`, in the same region, and unchanged after, so the mktemp trap idioms kept in rounds 8 and 9 stay allowed. The reviewer judged it safe in round 11. | Hem Singh | chat: "Keep it (Recommended)" |
| 2026-12-13 | When all the work is finished: merge to main, push, and release everything to npm (a version tag, per CONTRIBUTING.md "Making a release"). The release-phase approval is still asked at the gate. | Hem Singh | chat: "after finishing all work merge to main and push and then relase everything to npmJS also" |
| 2026-12-13 | After review round 10: fix all six blockers with the strictest simple rule (trap-action variables never known; `set` safe only for -e/-u/-x/pipefail-style options; any unusual `${…=` makes every variable unknown; fail closed on any parser error, size included), add kill/wait to the allow-list; then one more review round, and anything exotic found after that becomes a known issue rather than another round. | Hem Singh | chat: "Strict fixes, then cap (Recommended)" |
| 2026-12-12 | After review round 8: conda and mise come off the allow-list (they source config the agent can write); nvm, pyenv, rbenv, sdk, asdf stay. | Hem Singh | chat: "Take them off (Recommended)" |
| 2026-12-12 | A `trap` whose only signals are EXIT/0 counts as safe; `read`/`unset`/`getopts`/`local` with literal names set only those names (plus REPLY, OPTARG, OPTIND); `shopt` without `expand_aliases` is safe. | Hem Singh | chat: "Adopt both (Recommended)" |
| 2026-12-12 | Trap strings are read like `-c` strings in this item (refused when unreadable). | Hem Singh | chat: "Fix here (Recommended)" |
| 2026-12-12 | R7-N1: the tool managers nvm, conda, pyenv, rbenv, sdk, direnv, asdf and mise go on the allow-list (unless the command defines them itself), so `nvm use; npm test > $log` stays allowed; other functions still make later variables run-time names. (An earlier answer, "Allow outside targets", was withdrawn: a function could change the variable too.) | Hem Singh | chat: "Name the tool managers (Recommended)" |
| 2026-12-12 | After review round 7: a variable's value counts as known only if every command between the assignment and the use is on an allow-list of commands that can't set shell variables; anything else makes later variables run-time names. | Hem Singh | chat: "Allow-list (Recommended)" |
| 2026-12-11 | Plan questions: Q3 refuse lister output now, judging it by folders recorded as an improvement ("Refuse now (Recommended)"); Q1, Q2, Q4–Q9 the recommended option (a) ("Accept all (Recommended)"). | Hem Singh | chat |
| 2026-12-11 | Scope: every parseable open shell guard known issue: a redirect inside a double-quoted `$(…)`, `<<` inside arithmetic, `find -delete`/`-exec rm`, `git stash` push, `bash -c`/`sh -c` strings, run-time targets (`$f`, `$(…)`), `nohup rm`/`xargs rm`, and the 1,000-path docs-only wrong block. Links made by other programs and pre-existing hard links stay documented. | Hem Singh | chat: "All parseable ones (Recommended)" |
| 2026-12-11 | A target the guard can't know until the command runs counts as "could be any file": refused while code is blocked, and refused in every phase when it could reach a `work.md`, with a message saying to write the path literally (same rule as `eval`). | Hem Singh | chat: "Refuse if it could hit records (Recommended)" |

## Handoff
<!-- Rewritten (not appended) whenever someone stops working on this item. The next person,
     or the next AI session, starts here. -->
- **State:** Phase release since 2026-12-14. Last: QA passed (qa.md): 142 rows, full suite, no defects.
- **Next step:** Hem approves the release (release.md); then merge PR #34, push main, tag v1.2.9 so the release workflow publishes to npm; remove the fixed known-issue entries per the register\'s rule, with Hem told first.
- **Open questions:** none
- **Watch out for:** nothing yet

The history (phase changes, approvals with the approver's words, resets) is in `log.md`, written by
`oomm.sh`.
