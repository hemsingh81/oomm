# Flow cheat sheet

Every kind of work in the story as a diagram, who does each step, and where the story shows it. ⛔ marks a
gate: the stage waits for an allowed person's approval, recorded with their words. These are the Standard
preset's defaults. Any stage or gate can be switched on or off with `oomm-init stages`, within safe limits:
code always gets implement and review.

## Which kind of work is it?

| They say… | Tier | Story |
|-----------|------|-------|
| "We want customers to…", a business goal needing several features | **initiative** | Ch 3, 14 |
| "Add…", "build…", new or changed behaviour | **feature** | Ch 5–9 |
| "It's wrong", "it shows the wrong total": wrong behaviour customers can live with for now | **bug** | Ch 10 |
| "Prod is down", "checkout is failing": broken for customers **now** | **hotfix** | Ch 11 |
| "Upgrade…", "refactor…", "speed up…", infrastructure | **tech** | Ch 13 |
| "Can we…?", "is it possible…?", "how would we…?" | **spike** | Ch 4 |
| "Write tests for…" (tests only) | **test** | Ch 7 |
| Typo, copy, formatting, a config value: no behaviour change | **trivial** | Ch 13 |
| "How does…?", "why did we…?" | none: a **question** | Ch 5, 13 |
| "Log a known issue…", "add to the glossary…", "record that we decided…" | none: a **knowledge update** | Ch 4, 9, 13 |
| "Where are we?", "what needs me?" | none: **`oomm-status`** | Ch 3, 12 |

When unsure between two tiers, intake picks the higher one, says so, and lets you override it.

---

## Initiative (Ch 3, 14)

```mermaid
flowchart LR
  D["discovery ⛔<br/>PO writes · PO approves"] --> R["requirement (PRD)<br/>BA"]
  R --> P["plan ⛔<br/>TL: target architecture"]
  P --> B["breakdown ⛔<br/>PO · PO or TL approves"]
  B --> DL["delivery<br/>PO tracks children"]
  DL --> O["outcome<br/>PO: metrics vs targets"]
  O --> RT["retro<br/>TL"]
  B -. "each child created when started<br/>(import/new --parent)" .-> C[child items]
```

Initiatives never change code. Their records reach `main` early through docs-only pull requests, so that the
children can read them.

## Feature (Ch 5–9)

```mermaid
flowchart LR
  R["requirement<br/>BA"] --> S["spec ⛔<br/>BA · PO/BA approve"]
  S --> P["plan ⛔<br/>TL"]
  P --> IP["impl-plan ⛔<br/>Dev · TL/Dev approve"]
  IP --> I["implement<br/>Dev · test first"]
  I --> RV["review<br/>reviewer subagent"]
  RV --> SE["security<br/>security-reviewer"]
  SE --> Q["qa<br/>QA + qa subagent"]
  Q --> RL["release ⛔<br/>TL · TL/PO approve"]
  RL --> DP["deploy<br/>DevOps"]
  DP --> M["monitor<br/>DevOps"]
  M --> RT["retro<br/>TL"]
```

## Bug and tech (Ch 10, 13)

As a feature, **without spec**. For a bug, the requirement is a **reproduction** and the plan is the
**proven root cause**. For tech work, the job is to prove that the behaviour doesn't change.

## Hotfix (Ch 11)

```mermaid
flowchart LR
  R["requirement<br/>incident record"] --> P["plan ⛔<br/>smallest safe fix"]
  P --> I[implement] --> RV[review] --> SE[security] --> Q[qa] --> RL["release ⛔"] --> DP[deploy] --> M[monitor] --> RT["retro<br/>blameless postmortem"]
  X["expedite<br/>(approver's words)"] -. "defers approvals<br/>before implement" .-> I
  RT -. "can't close until" .-> CE["confirm-expedite"]
```

The branch comes from what's deployed in production. Expedite defers **only** the approvals before
implement. Review, security, QA and the release approval still apply.

## Spike (Ch 4)

```mermaid
flowchart LR
  R["requirement<br/>question · time box · exit criteria"] --> S["spike<br/>throwaway prototype (code allowed)<br/>spike.md · ADR · recommendation"]
```

## Test (Ch 7)

`requirement → implement → review → qa`. It may change **test files only**, and the edit hook enforces it.

## Trivial (Ch 13)

`implement → review → release ⛔`. No behaviour change, but still reviewed and approved.

---

## Going backwards (all normal)

| Situation | Command | Story |
|-----------|---------|-------|
| An approved document must change (customer changed their mind) | `reset <id> spec "<reason>"` | Ch 6 |
| Security finding (critical or high) fixed after review | `reset <id> review "security fix"` | Ch 7 |
| QA finds a defect | `reset <id> implement "<defect>"` | Ch 7 |
| Code must change after the release approval | `reset <id> implement "<reason>"` | Ch 8 |

`reset` reopens the item at that stage and clears that approval and every later one. Jira, the board and
`log.md` all show it.

## Exceptions (all in Chapter 12)

| Situation | What stops you | What to do instead |
|-----------|----------------|--------------------|
| Code before approvals | Edit hook, git pre-commit hook, pull request check | Finish the stage; try ideas in a spike |
| `--no-verify` | Pull request check; protected `main` | Use it only when a hook is genuinely broken |
| Hand-edited approval | Edit hook; roster check on `main`; with `approvals_via_pr`, the approver's own comment | `approve --quote` or `/oomm approve` |
| Approver away | `status --due`, daily issue | Another allowed approver; record the delegation |
| Tracker down | Nothing (a `tracker:` warning) | `tracker sync <id>` later |
| Stopping without a handoff | Stop hook, `oomm.sh check` | Rewrite the Handoff |
| Duplicate request | Intake searches first | Push branches early |
| Generated tool file edited | Pull request check | Edit the source, then `tools sync` |
| Production emergency | Approvals before implement | `expedite`, then `confirm-expedite` |

---

## Every command in the story

| Command | What it did in the story | Chapter |
|---------|--------------------------|---------|
| `./install.sh <repo> --tools …` | Installed Oomm without overwriting anything | 2 |
| `oomm-init` (`team`, `stages`, …) | Set up the process, added Siddharth, turned on `approvals_via_pr`, made QA a gate | 2, 5, 12, 14 |
| `oomm.sh setup` · `doctor` | One-time per clone; check the machine | 2 |
| `oomm-sync bootstrap` · `oomm-sync` | Documented the existing system; monthly dusting | 2, 13 |
| `oomm-status` · `status <id>` · `status --due` | The board; one item; what's overdue (and the daily issue) | 3, 9, 12 |
| `find <words>` | Intake's search for existing work | 3, 11, 12 |
| `import <ticket> [--parent <id>]` | Created items from Jira tickets | 3, 5, 10, 11, 13 |
| `new <id> <tier> "<title>"` | Created an item without a ticket | 7 |
| `pack <id> --phase <phase>` | A brief for Kavita's Claude chat on claude.ai | 3, 8 |
| `advance <id> "<note>"` · `--to <phase>` | Finished a stage; caught up after an expedite | everywhere, 11 |
| `approve <id> <phase> --quote "…" [--by … --via …]` | Recorded approvals given at a desk, standup or chat | 3, 5 |
| `/oomm approve <phase>` (pull request comment) | Approvals from GitHub, phone and plane | 5, 6, 8, 11, 12, 13 |
| `wait <id> "<who: what>"` | Showed who an item was waiting on | 5, 8 |
| `take <id>` | Picked up someone else's item | 5, 12 |
| `reset <id> <phase> "<reason>"` | Change of mind, security fix, QA defect | 6, 7 |
| `expedite` · `confirm-expedite` (or `/oomm confirm-expedite`) | Production emergency, then confirmation | 11 |
| `kb new adr\|known-issue\|improvement\|runbook "…"` | Knowledge kept where it'll be found (types and folders: `knowledge.types`) | 4, 9, 10, 11 |
| `process` | The whole process on one page: stages, who does and approves each, team, where documents go | 2 |
| `drift` · `stale` · `index` | Docs checked against code; registers re-indexed | 6, 8, 13 |
| `tracker sync <id>` | Caught Jira up after an outage | 12 |
| `tools sync` | Regenerated each AI tool's files after editing `AGENTS.md` | 12 |
| `check` | What the stop hook runs; refuses an unwritten handoff | 6, 12 |
| `metrics` | Showed the retro where work waited and what was reopened | 14 |

Not in the story, but there for any team: `init` (set up the process in a terminal), `status --html`
(the board as a web page), `audit` (who approved what, for compliance) and `notify` (Slack or Teams
messages about what waits on whom). See SETUP.md, *Daily use*.
