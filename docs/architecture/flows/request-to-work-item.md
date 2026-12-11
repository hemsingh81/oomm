---
id: request-to-work-item
title: Request to work item
owner: tech-lead
last_reviewed: 2026-12-09
sources: template/.oomm/hooks/run.sh, template/.oomm/hooks/prompt-context.sh, template/.oomm/tools.sh, template/.oomm/oomm.sh, template/.oomm/lib.sh, template/.agents/skills/oomm-intake/SKILL.md, template/docs/work/_templates/work.md
status: draft
---

# Flow: Request to work item

**Trigger:** a person types a message in an AI tool. · **Outcome:** the assistant has `[oomm]` context
lines saying who is typing, which item the message may be about and what kind of request it looks like;
for new work, `docs/work/<id>/work.md` and `log.md` exist on the current branch at the tier's first phase.

```mermaid
sequenceDiagram
  actor P as Person
  participant T as AI tool
  participant H as hooks/run.sh
  participant C as prompt-context.sh
  participant E as oomm.sh
  participant W as docs/work/ID
  P->>T: message in own words
  T->>H: prompt event as JSON
  H->>C: prompt text
  C->>C: reserved command? first use? who is typing
  C->>C: match ids and titles from cache and checkout
  C->>C: classify intent, describe this branch's items
  C-->>H: oomm context lines
  H-->>T: context in the tool's format
  Note over T: tools without a prompt hook run oomm.sh route instead
  T->>E: find key words
  E-->>T: matching items on every branch
  alt nothing matches
    T->>E: new ID TIER title
    E->>W: work.md from template, front matter set
    E->>W: log.md first row
    E-->>T: phases and next skill
  end
  T->>T: run the skill for the item's current phase
  T->>E: advance ID note
  E->>W: phase, waiting_on, Handoff, log row
```

## Steps
| # | Step | Code | Notes |
|---|------|------|-------|
| 1 | The tool's prompt hook calls `run.sh <flavour> prompt` (Claude-format tools via `.claude/settings.json`) | `template/.oomm/tools.sh:169-174`, `template/.oomm/hooks/run.sh:104-117` | Antigravity calls it before every model request, so a checksum per conversation adds context once per message (`run.sh:107-115`) |
| 2 | `run.sh` pulls the prompt out of any tool's input shape | `template/.oomm/hooks/run.sh:73` | No jq: exit 0, nothing added (`run.sh:24`) |
| 3 | Tool-generated messages (`<task-notification>`) are ignored | `template/.oomm/hooks/prompt-context.sh:16-18` | So a subagent's "approved" is never read as a person's |
| 4 | `oomm-init`, `oomm-status`, `oomm-sync` at the start route straight to their skill | `template/.oomm/hooks/prompt-context.sh:22-28` | |
| 5 | First use: `detect --write` saves detected commands and `initialized: auto` | `template/.oomm/hooks/prompt-context.sh:30-44`, `template/.oomm/oomm.sh:801-911` | |
| 6 | Note if this clone has no git hook; say who is at the keyboard and their roles | `template/.oomm/hooks/prompt-context.sh:46-56` | Roles only in team mode |
| 7 | Match the prompt to work items on any branch: ids (score 100) or shared significant words | `template/.oomm/hooks/prompt-context.sh:58-90`, `template/.oomm/lib.sh:414-433` | Cache `oomm-items.tsv` refreshed in the background when older than 10 min; this checkout wins over it |
| 8 | Classify intent by ordered regexes (agent, status, knowledge, question, approve, release, test, review, incident, deploy, implement, bug, feasible, work) | `template/.oomm/hooks/prompt-context.sh:92-158` | Negated verbs removed first (`:96`); misroutes go in `.oomm/evals/routing.tsv` |
| 9 | Describe this branch's active items, their next skill and model class; follow-ups from other branches | `template/.oomm/hooks/prompt-context.sh:160-207` | |
| 10 | `run.sh` returns the text in the tool's format | `template/.oomm/hooks/run.sh:49-61` | |
| 11 | Tools with no prompt hook: `AGENTS.md` tells the assistant to run `oomm.sh route`, which feeds the same script | `template/.oomm/tools.sh:473-476`; session hook for Cursor/Copilot `template/.oomm/hooks/run.sh:118-122` | |
| 12 | `oomm-intake` runs `find` first, so known work is continued | `template/.agents/skills/oomm-intake/SKILL.md:9`, `template/.oomm/oomm.sh:618-645` | `find` scans local and remote branches active in the last 180 days (`collect_items`, `:530-569`) |
| 13 | `new <id> <tier> "<title>"`: validates id and tier, copies the template, sets front matter, Handoff placeholder, first log row, refreshes cache | `template/.oomm/oomm.sh:81-130` | `--ticket` or a ticket-shaped id links a tracker ticket (`:96-101`, `:126-129`) |
| 14 | The assistant runs the current phase's skill; `advance` finishes it | `template/.oomm/oomm.sh:133-197` | Rules in [gates and approvals](gates-and-approvals.md) |

## Failure handling
| What fails | What happens | What the user sees |
|------------|--------------|--------------------|
| `config.json` missing or invalid | Built-in default tiers and gates are used | `[oomm] ... default process in use. Suggest the user types oomm-init.` (`prompt-context.sh:31-32`) |
| Match is uncertain | Only matches with score >= 2, or a single match, are shown | "may be about work item …, Confirm with the user if unsure" (`prompt-context.sh:81-90`) |
| Invalid id, existing folder, tier not enabled, missing template | `new` stops before writing | `oomm: id '…' may only contain …` etc. (`oomm.sh:93-104`) |
| Tracker down or no credentials | Item is created; ticket not updated | `tracker: …` warning with the retry command (`tracker.sh:315-332`) |
| Assistant stops with the Handoff placeholder still there | Stop hook sends it back | "its Handoff still says `<fill in before stopping>`" (`check-on-stop.sh:45-47`) |

## Related
[Gates and approvals](gates-and-approvals.md) · [Edit guard and PR check](edit-guard-and-pr-check.md) ·
[Data model](../data-model.md) · `template/.oomm/evals/routing.tsv` (routing cases).
