---
title: Glossary
owner: business-analyst
last_reviewed: 2026-12-09
sources: template/AGENTS.md, template/.oomm/PROCESS.md, template/.oomm/lib.sh, template/.oomm/oomm.sh, template/.oomm/tools.sh, template/.oomm/config.json, template/.oomm/generated.txt, docs/work/_templates/work.md, SETUP.md
status: draft
---

# Glossary

Domain terms as the business uses them, and what they're called in the code when that differs.
Paths starting `.oomm/`, `.agents/` or `AGENTS.md` are under `template/` in this repository.

| Term | Meaning | Name in code | Notes |
|------|---------|--------------|-------|
| Work item | One piece of work: a folder holding its state, history and phase documents. | `docs/work/<id>/`; `work_items()` (`lib.sh:336`) | Defined in `AGENTS.md:82-84`. |
| `work.md` | A work item's state: tier, branch, phase, owner, `waiting_on`, approvals, Context and decisions, Handoff. | front matter read by `fm()` (`lib.sh:291`) | Template: `docs/work/_templates/work.md`. |
| `log.md` | A work item's history, one row per engine change, stamped in UTC. Only `oomm.sh` writes it. | `log_row()` (`oomm.sh:45`) | Merged with git's union driver (`PROCESS.md:96-97`). |
| Tier | The kind of work, which decides its phases: initiative, feature, bug, tech, hotfix, spike, test, trivial. | `process.tiers` (`config.json:13-90`) | `AGENTS.md:85-88`; changed only with `retier`. |
| Phase (stage) | One step of a tier's lifecycle, with a skill and an output document. | `ALL_PHASES` (`lib.sh:28`) | "Stage" in user docs, "phase" in code. Table: `AGENTS.md:90-107`. |
| Gate (⛔) | A phase that waits for a recorded approval before the item moves on. | `process.gates` (`config.json:91-98`); `<phase>_approved` flag via `gate_flag()` (`lib.sh:134`) | `impl-plan` is stored as `impl_plan_approved`. |
| Approval | A gate passed by an allowed person, recorded with their exact words. | `oomm.sh approve <id> <phase> --quote` (`cmd_approve`, `oomm.sh:210`) | Never from another agent's report (`AGENTS.md:124-132`). |
| Approver | A role allowed to approve a gate. | `team.approvers` (`config.json:121-147`) | Checked against the roster in team mode (`PROCESS.md:68-69`). |
| Relayed approval | An approval given somewhere else (Slack, a call) and recorded by someone else. | `--by "Name <email>" --via "<where>"` | The engine refuses `--by` without `--via` (`PROCESS.md:65-67`). |
| Four eyes | Whoever changed a phase's document may not approve it. | `process.require_distinct_approver` | On in Strict (`SETUP.md:193-196`). |
| Approvals via PR | New approvals count only from the approver's `/oomm approve <phase>` comment on the pull request (GitHub). | `process.approvals_via_pr` | On in Strict (`SETUP.md:197-198`, `SETUP.md:501-506`). |
| Signed approval | An approval accepted only from a commit signed by the approver, or their PR comment. | `process.require_signed_approvals` | `SETUP.md:199-229`. |
| Code freeze | After the release approval, or once an item is done, its code may not change until `reset`. | checked by hooks, pre-commit and PR check | `AGENTS.md:182`, `PROCESS.md:74-75`, `SETUP.md:186-192`. |
| Roster | The team members, their emails, GitHub handles, optional Slack ids and roles. | `team.members` (`config.json:120`) | Read from the default branch by the PR check (`SETUP.md:182-185`). |
| Role | A responsibility such as product-owner or qa; a person may hold several. | `team.roles` (`config.json:112-119`) | `SETUP.md:161-163`. |
| Phase owner | The role that usually does a phase. | `team.phase_owners` (`config.json:148-166`) | Drives STOP and handoffs. |
| Solo / team mode | Whether approvals are checked against a roster. | `team.mode` (`config.json:111`) | Default `solo`. |
| STOP | Engine output when the next phase belongs to another role: write the Handoff and say who to tell. | `oomm.sh:164` | `AGENTS.md:118-119`. |
| Handoff | The section of `work.md` that tells the next person the state, next step, open questions and warnings. | placeholder `HANDOFF_TODO` = `<fill in before stopping>` (`lib.sh:37`) | The stop hook and `check` refuse the placeholder (`AGENTS.md:138-140`). |
| Context and decisions | The table in `work.md` where decisions made outside the documents are recorded (what, who, when, source). | heading in `work.md` | `AGENTS.md:135-137`. |
| Waiting on | Who or what an item is blocked on. | `waiting_on` front matter; `oomm.sh wait` (`oomm.sh:318`) | Shown on the board. |
| Take | Picking up someone else's work item. | `oomm.sh take` (`oomm.sh:329`) | `AGENTS.md:146-148`. |
| Advance | Finishing the current phase; refuses if its document or approval is missing. `--to` catches up several phases. | `cmd_advance` (`oomm.sh:169`) | `AGENTS.md:116-117`. |
| Adopt | Bringing work already in progress without a work item into the process by writing the missing documents after the fact. | `advance --to <phase>` | `SETUP.md:274-275`, `AGENTS.md:117`. |
| Reset | Reopening an item at an earlier phase, clearing that approval and every later one. | `cmd_reset` (`oomm.sh:253`) | `AGENTS.md:120-122`. |
| Retier | Changing an item's tier; it restarts at the new tier's first phase with no approvals. | `cmd_retier` (`oomm.sh:277`) | Moving to a tier with fewer gates needs an approver (`PROCESS.md:56-59`). |
| Expedite | In a production emergency, an approver lets a hotfix start before its earlier approvals; they must be confirmed afterwards. | `cmd_expedite` (`oomm.sh:340`), `confirm-expedite` (`oomm.sh:365`); `expedited` flag; `process.expedite_tiers` | `PROCESS.md:77-86`. |
| Follow-up phases | Phases done after the branch is merged or not tied to one branch: delivery, deploy, monitor, outcome, retro. | `FOLLOW_UP_PHASES` (`lib.sh:31`) | Recorded per *After merge* (`PROCESS.md:88-97`). |
| Out-of-phase rule | When asked for something the phase can't do yet, say what's left and offer what can be done now; never skip or refuse. | — | `AGENTS.md:69-77`. |
| Ad-hoc mode | A review or test done outside the item's phase: a report, no phase change. | — | `AGENTS.md:61-62`; ad-hoc test reports go to `docs/quality/reports/` (`oomm-qa` SKILL.md:39). |
| Skill | Instructions for one phase or command, in the Agent Skills format. | `.agents/skills/oomm-*/SKILL.md` (21) | `AGENTS.md:24-27`. |
| Team additions | A team's own rules for a skill, kept across upgrades. | `.oomm/custom/<skill>.md` | `AGENTS.md:25-27`, `SETUP.md:231-236`. |
| Subagent | An agent run in a fresh context: `reviewer`, `security-reviewer`, `qa` judge work they didn't write; `author`, `investigator`, `runner` do deep or mechanical work. | `.oomm/agents/*.md` | `AGENTS.md:28-35`. |
| Model class | deep, standard or light: which model a phase, skill or subagent runs on. | `models` (`config.json:311-379`) | `PROCESS.md:6-32`. |
| Preset | A ready-made set of tiers and gates: Lightweight, Standard (default), Strict. | `.oomm/presets/*.json`; `process.preset` | `USE-CASES.md:29-33`. |
| Reserved commands | `oomm-init`, `oomm-status`, `oomm-sync`: words that, at the start of a message, always mean only that command. | routed by `hooks/prompt-context.sh` | `AGENTS.md:42-48`. |
| `[oomm]` lines | Facts a prompt hook adds to each prompt: who is typing and their roles, the work item it may be about, the kind of request, this branch's items. | output of `hooks/prompt-context.sh` | `AGENTS.md:21-23`, `AGENTS.md:51-53`. |
| Route | Producing the `[oomm]` lines on demand, for tools without a prompt hook. | `cmd_route` (`tools.sh:473`) | `AGENTS.md:22-23`. |
| Intent | The kind of request the router recognises (question, status, approve, test, review, incident, work and others). | `routing.tsv` column 2 | `.oomm/evals/routing.tsv` header. |
| Routing evals | Real phrasings with the expected intent and work item, run against the prompt hook. | `.oomm/evals/run-routing-evals.sh` | `SETUP.md:280-281`. |
| Check | Verifies the records are consistent (the stop hook's rules) for tools without a stop hook. | `cmd_check` (`tools.sh:478`) | `AGENTS.md:38-39`. |
| Pack | A brief for chat assistants that can't see the repository. | `cmd_pack` (`tools.sh:572`) | `SETUP.md:531-532`. |
| Generated tool files | Each AI tool's copies of skills, subagents, hooks and settings, written from the sources; never edited by hand. | listed in `.oomm/generated.txt`; header `GEN_NOTE` (`tools.sh:17`) | Regenerated by `oomm.sh tools sync`; `tools check` fails if stale (`TOOLS.md:19-22`). |
| Oomm markers | Comments that fence Oomm's part of a shared file, replaced on upgrade. | `<!-- oomm:process:start -->` … `<!-- oomm:process:end -->` | `AGENTS.md:11`, `AGENTS.md:187`. |
| Always-editable paths | Paths that need no work item: `docs/`, `.oomm/`, the AI tools' folders, the instruction files. | `EXEMPT_REGEX` (`lib.sh:24`) | `PROCESS.md:141-146`. |
| Test paths | Files a `test`-tier item may change. | `DEFAULT_TEST_PATHS` (`lib.sh:34`); `process.path_rules.test` | `AGENTS.md:86`. |
| Knowledge base | The `docs/` folder: living pages, registers and work items. | — | Map: `docs/README.md`. |
| Living page | A docs page describing the system as it is now, with `owner`, `sources` and `last_reviewed` front matter. | `kb_pages()` (`oomm.sh:949`) | `docs/README.md` (*Two kinds of documentation*). |
| Promote | Moving lasting knowledge from a work item into living pages at release. | — | `docs/README.md` (*Two kinds of documentation*). |
| Register | A folder of one-file-per-entry records with a generated index: ADRs, known issues, improvements, and any type a team adds. | `knowledge.types` (`config.json:229-297`); `oomm.sh kb new`, `index` | `AGENTS.md:156-158`. |
| Drift | A living page whose `sources` changed on this branch without the page changing. | `cmd_drift` (`oomm.sh:951`) | `--strict` exits 3 when found. |
| Stale | A living page whose code changed after its `last_reviewed`, or not reviewed for `stale_after_days` (default 90). | `cmd_stale` (`oomm.sh:975`); `knowledge.stale_after_days` (`config.json:228`) | `SETUP.md:358`. |
| Related context | Docs pages and past work items that share code with a work item. | `cmd_related` (`related.sh:98`) | `SETUP.md:401-415`. |
| Due / overdue | Deployments not confirmed, watch windows ended, items waiting or idle for days. | `due_reason()` (`oomm.sh:578`); `status --due` | `SETUP.md:360`. |
| Watch window | How long the monitor phase watches a released change; once it has passed, the item is listed as due. | `release.watch_window` (`config.json:211`); `due_reason()` (`oomm.sh:584-587`) | Default `24h`. |
| Team board | Every work item on every branch: phase, owner, waiting on, overdue. | `cmd_status` (`oomm.sh:687`); `oomm-status` | Reads pushed branches only (`SETUP.md:522`). |
| Dashboard | The board as one self-contained web page. | `status --html` (`status_html()`, `oomm.sh:649`); `.oomm/dashboard.html` | `SETUP.md:365-376`. |
| Delivery metrics | Cycle time, waiting for approval, time per stage, rework, from `log.md`. | `cmd_metrics` (`reports.sh:75`) | `SETUP.md:417-431`. |
| Approvals audit | Every approval, expedite, confirmation, reopening and tier change, with the approver's words. | `cmd_audit` (`reports.sh:147`) | `SETUP.md:433-445`. |
| Tracker | An external ticket system (Jira, GitHub Issues, Azure Boards) linked to work items; never blocks the process. | `tracker` (`config.json:219-226`); `tracker.sh` | `PROCESS.md:99-111`. |
| Process changes log | Record of when and why the team's way of working changed. | `docs/process-changes.md` | `SETUP.md:362-363`. |
| Learnings | One line per finished work item, read by intake. | `docs/work/LEARNINGS.md` | — |
| Setup | One-time per-clone step: installs the git hook, writes tool files, checks prerequisites. | `cmd_setup` (`tools.sh:489`) | `SETUP.md:62-65`. |
| Owned files | Files the installer replaces on upgrade; everything else in a project is kept. | `owned()` (`install.sh:130`) | `CONTRIBUTING.md` (*Making a release*). |
