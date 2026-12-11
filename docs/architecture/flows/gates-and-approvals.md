---
id: gates-and-approvals
title: Gates and approvals
owner: tech-lead
last_reviewed: 2026-12-09
sources: template/.oomm/oomm.sh, template/.oomm/lib.sh, template/.oomm/ci/oomm-pr-command.sh, template/.oomm/hooks/check-on-stop.sh
status: draft
---

# Flow: Gates and approvals

**Trigger:** the assistant finishes a phase (`advance`) or a person approves a gate (in the chat, or
`/oomm approve` on the pull request). · **Outcome:** the item moves to its next phase only when the
phase's document exists and, at a gate, an allowed person's approval is recorded with their words.

```mermaid
sequenceDiagram
  actor A as Assistant
  actor Ap as Approver
  participant E as oomm.sh
  participant L as lib.sh checks
  participant W as work.md and log.md
  A->>E: advance ID note
  E->>W: read tier, phase, gate flag
  alt document missing, or gate not approved
    E-->>A: refuse, say what is missing
  end
  A->>E: wait ID with approver roles and phase
  E->>W: waiting_on, log row
  Ap-->>A: approval in own words
  A->>E: approve ID phase --quote words
  E->>L: relay_problem, approver_problem, distinct_problem
  alt release gate and uncommitted code
    E-->>A: refuse, commit the code first
  end
  E->>W: gate_approved true, gate_approved_by who via where on date
  E->>E: advance_once with the quote as note
  E->>W: phase = next, waiting_on, Handoff, log row with quote
  opt next phase belongs to another role
    E-->>A: STOP, write the Handoff and say who to tell
  end
  Note over A,W: later, if something approved must change
  A->>E: reset ID phase reason
  E->>W: clear this gate and every later one, phase = phase
```

## Steps
| # | Step | Code | Notes |
|---|------|------|-------|
| 1 | `advance` refuses if the current phase's document is missing | `template/.oomm/oomm.sh:139-140` | Document name from `output_of` (`template/.oomm/lib.sh:130-136`); `implement` and `delivery` have none |
| 2 | `advance` refuses at a gate whose flag isn't `true` | `template/.oomm/oomm.sh:141-143` | Gates come from `process.gates` (`template/.oomm/lib.sh:105-111`) |
| 3 | Closing (next phase `done`): an expedited item needs `confirm-expedite`; on the item's branch the code must be committed | `template/.oomm/oomm.sh:145-151`, `template/.oomm/lib.sh:437-449` | Commit-before-close (v1.2.8): done freezes the code as committed |
| 4 | Move: set `phase`, `waiting_on` (phase owner in team mode), log row, Handoff with placeholder | `template/.oomm/oomm.sh:152-157`, `template/.oomm/lib.sh:271-276` | |
| 5 | STOP when the next phase's usual owner role isn't one of the current person's roles | `template/.oomm/oomm.sh:161-166` | Team mode only; `advance --to` hides STOP while catching up (`:192-194`) |
| 6 | `wait <id> "<who: what>"` records who it is blocked on | `template/.oomm/oomm.sh:318-327` | Empty text clears it |
| 7 | `approve` needs `--quote` with the approver's words | `template/.oomm/oomm.sh:223` | |
| 8 | With `process.approvals_via_pr`, `approve` outside CI refuses and points to `/oomm approve` | `template/.oomm/oomm.sh:200-208`, `:224` | |
| 9 | Approving for someone else needs `--via "<where>"` | `template/.oomm/oomm.sh:225`, `template/.oomm/lib.sh:235-238` | |
| 10 | Phase must be in the tier, be a gate, and its document must exist | `template/.oomm/oomm.sh:229-232` | |
| 11 | Release gate: refuses while code outside the exempt paths is uncommitted | `template/.oomm/oomm.sh:233-236`, `template/.oomm/lib.sh:438-443` | Commit-before-release (v1.2.8) |
| 12 | Role check: the person must be in the roster with a role in `team.approvers[phase]` | `template/.oomm/oomm.sh:237-238`, `template/.oomm/lib.sh:279-291` | Solo mode (no members): anyone |
| 13 | Optional `require_distinct_approver`: whoever changed the document can't approve it | `template/.oomm/oomm.sh:239-240`, `template/.oomm/lib.sh:242-253` | Uses `git log` authors and uncommitted changes |
| 14 | Record flag and `_by` (`who[ via where] on date`), clear `waiting_on` | `template/.oomm/oomm.sh:241-243` | |
| 15 | If the item is at that phase, advance with `Approved by …: "<quote>"` as the note; otherwise only a log row | `template/.oomm/oomm.sh:245-249` | Then tracker comment (`:250`) |
| 16 | `/oomm approve <phase> [<item>]` on a PR: CI maps the GitHub login to a roster member and runs the same `approve` with `--via "pull request N"`, commits as `oomm[bot]`, pushes, re-runs the check | `template/.oomm/ci/oomm-pr-command.sh:22-81`, `:57-70` | Only OWNER/MEMBER/COLLABORATOR (`:22-25`); roster from the default branch |
| 17 | `reset <id> <phase>` clears that gate and every later gate, sets the phase, logs the reason | `template/.oomm/oomm.sh:253-272` | |
| 18 | `retier` restarts at the new tier's first phase with every approval cleared; dropping gates needs someone who may approve the first dropped gate | `template/.oomm/oomm.sh:274-316` | |
| 19 | Emergency: `expedite` marks gates before implement `EXPEDITED`; `confirm-expedite` by an approver is required before close | `template/.oomm/oomm.sh:339-383` | Only `process.expedite_tiers` (default `hotfix`) |
| 20 | Stop hook, pre-commit and PR check re-verify: every earlier phase has its document and, at gates, `true` with a non-empty `_by` | `template/.oomm/hooks/check-on-stop.sh:49-62` | PR check also re-checks each new approval's role against the default-branch roster (`template/.oomm/ci/oomm-pr-status.sh:224-248`) |

## Failure handling
| What fails | What happens | What the user sees |
|------------|--------------|--------------------|
| No quote | Nothing recorded | "an approval needs the approver's own words …" (`oomm.sh:223`) |
| Person lacks the role, or isn't in the roster | Nothing recorded | Allowed roles and the people who hold them (`lib.sh:282-290`) |
| Uncommitted code at release approval or close | Nothing recorded | "commit the code first …: … freezes the code as committed" (`lib.sh:445-449`) |
| `approvals_via_pr` and a local `approve` | Refused | "the approver comments '/oomm approve …' on the pull request" (`oomm.sh:207`) |
| Approval edited into `work.md` by hand | Edit hook refuses; pre-commit refuses without the `Approved by` log row; PR check refuses wrong roles | See [edit guard and PR check](edit-guard-and-pr-check.md) |
| PR commenter not in roster | Nothing recorded | Bot reply asking to add their `github` handle (`oomm-pr-command.sh:39-44`) |
| Bot push blocked by branch protection | Recorded locally in CI only | "recorded, but pushing … failed" (`oomm-pr-command.sh:62`) |

## Related
[Request to work item](request-to-work-item.md) · [Edit guard and PR check](edit-guard-and-pr-check.md) ·
[Data model](../data-model.md) (approval record) · `template/.oomm/PROCESS.md` *Approvals: details*, *Expedite*.
