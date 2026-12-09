---
title: Product overview
owner: product-owner
last_reviewed: 2026-12-09
sources: README.md, SETUP.md, USE-CASES.md, template/AGENTS.md, template/.oomm/PROCESS.md, template/.oomm/TOOLS.md, template/.oomm/config.json, template/.oomm/presets/, package.json
status: draft
---

# Product overview

## What it is
Oomm (npm package `oomm-ai-kit`, version 1.2.8: `package.json:3`, `template/.oomm/VERSION`) is a set of
files added to a git repository that makes AI coding assistants follow one engineering process and keep
one shared memory in the repository (`README.md:3-8`). It is a bash 3.2+ and `jq` engine
(`template/.oomm/oomm.sh`, `template/.oomm/lib.sh:3`), instructions read by every assistant
(`template/AGENTS.md`), one skill per phase (`template/.agents/skills/`, 21 skills), subagents
(`template/.oomm/agents/`), hooks for each AI tool, a git pre-commit hook and a pull request check
(`template/.oomm/PROCESS.md:113-148`). `install.sh` copies `template/` into a project
(`README.md:122-124`); this repository's own `.oomm/`, `.agents/` and `.claude/` are an installed copy used to
build Oomm with Oomm.

## Who it's for
Teams whose members use AI assistants on a shared git repository. The roles are configurable; the
defaults are in `template/.oomm/config.json:112-119`.

| User / persona | What they need from it |
|----------------|------------------------|
| product-owner | Approve discovery, spec, breakdown and release (`config.json:121-147`); see what needs them (`oomm-status`); check outcomes against goals (`PROCESS.md:40`) |
| business-analyst | Own requirement and spec (`config.json:150-151`); approve specs; keep the glossary and feature pages (`docs/README.md`) |
| tech-lead | Approve plans, implementation plans and releases; own plan, release and retro (`config.json:129-165`) |
| developer | Implement, review and security phases; approve implementation plans (`config.json:136-158`); continue anyone's work from its handoff |
| qa | Own the qa phase and, where the gate is on (Strict preset), approve it (`config.json:140-142`, `presets/strict.json`) |
| devops | Own deploy and monitor (`config.json:162-163`); runbooks |
| Managers and auditors | Delivery metrics and an export of every approval with the approver's words (`README.md:32-34`) |
| People without a terminal | The board as a web page, and Slack or Teams messages (`README.md:29-31`, `SETUP.md:365-399`) |
| Solo developer | `team.mode` `solo` (the default, `config.json:111`): the same process without a roster |

## Why it exists
The problem, as written in `README.md:19-21` and `SETUP.md:346-348`: on a team using AI assistants,
decisions are made in chats nobody else sees, half-done work sits on someone's branch, docs drift from
the code, and each assistant works its own way. Oomm moves that context into the repository: plain-language
requests, enforced approvals, visible work across branches, metrics and audit, docs that keep up with the
code, and a tracker link (`README.md:23-38`).

How success is measured: Unknown — ask product-owner. (No goals or adoption metrics are written in the
repository. `oomm.sh metrics` measures delivery inside a project, not Oomm's own success.)

## Main capabilities
There are no pages in `product/features/` yet; each item links to where it is described today.

| Capability | What it does | Described in |
|------------|--------------|--------------|
| Tiers, phases and gates | Eight kinds of work (initiative, feature, bug, tech, hotfix, spike, test, trivial), each with its phases; gated phases wait for a recorded approval. Three presets: Lightweight, Standard, Strict | `config.json:13-98`, `presets/`, `SETUP.md:318-342` |
| Work items | `docs/work/<id>/`: `work.md` (state, approvals, decisions, handoff), `log.md` (history), one document per phase | `template/AGENTS.md:82-107` |
| State changes through one engine | `new`, `advance`, `approve --quote`, `reset`, `retier`, `wait`, `take`, `expedite`, `confirm-expedite` | `oomm.sh:1276-1319`, `PROCESS.md:47-62` |
| Approvals with the approver's words | Role checked against the roster; relayed approvals need `--via`; optional four eyes, PR-comment-only and signed approvals | `PROCESS.md:64-75`, `SETUP.md:180-229` |
| Plain-language routing | A prompt hook (or `oomm.sh route`) adds `[oomm]` lines: who is typing, the work item it may be about, the kind of request | `SETUP.md:263-281`, `template/.oomm/hooks/prompt-context.sh` |
| Enforcement | Tool hooks block code changes until approvals are recorded and freeze code after release approval; a stop hook refuses inconsistent records; the git pre-commit hook and the PR check apply the same rules | `template/AGENTS.md:178-186`, `PROCESS.md:113-148` |
| Knowledge base | `docs/` map, living pages with `sources`, registers (ADRs, known issues, improvements), `drift`, `stale`, `related`, `index` | `docs/README.md`, `SETUP.md:356-359`, `SETUP.md:401-415` |
| Team board, dashboard, metrics, audit | `oomm-status`, `status --html`, `status --due`, `metrics`, `audit` | `SETUP.md:238-445` |
| Notifications | Daily and per-push Slack / Teams messages from the GitHub workflow; `notify` from a terminal | `SETUP.md:378-399`, `template/.oomm/notify.sh` |
| Tracker | Jira, GitHub Issues, Azure Boards: `import`, `tracker link`, comments and status moves; never blocks the process | `SETUP.md:283-316`, `template/.oomm/tracker.sh` |
| Multi-tool support | Claude Code, Copilot, Cursor, Codex, Gemini, Antigravity, Devin/Windsurf and Kiro get generated files; others read `AGENTS.md` | `template/.oomm/TOOLS.md:32-55`, `SETUP.md:67-71` |
| Model routing | Deep, standard and light work classes, run through subagents | `PROCESS.md:6-32`, `config.json:311-379` |
| Setup and upgrade | Installer with checksum (and optional attestation) checks, `init` wizard, `oomm-init`, zero-setup `detect`, `upgrade`, `migrate` from Spec Kit, Kiro, BMAD and rule files | `SETUP.md:24-145` |
| Routing evals | Real phrasings with the expected intent and work item, checked against the prompt hook | `template/.oomm/evals/`, `SETUP.md:280-281` |

## What it doesn't do
From `SETUP.md:472-532` and `USE-CASES.md`:
- **It doesn't run or control the AI tools.** Hooks are guard rails; tools without usable hooks rely on
  the git hook and the PR check (`SETUP.md:484-489`, `TOOLS.md:24-30`).
- **It doesn't prove identity by default.** Identity is `git config user.email`; proof needs
  `approvals_via_pr` or signed approvals (`SETUP.md:481-483`).
- **The shell guard catches common write forms, not all** (`SETUP.md:490-492`); `--no-verify` skips the
  git hook but not the PR check (`SETUP.md:493`).
- **It doesn't switch the main conversation's model**; deep and light work go to subagents
  (`SETUP.md:473-477`).
- **The tracker link is one-way after import** (`SETUP.md:510-512`).
- **It doesn't see unpushed work** (`SETUP.md:522`).
- **It doesn't invent evidence** from deployments, monitoring or analytics (`SETUP.md:529-530`).
- **Slack and Teams messages are sent only from GitHub**; other CI systems schedule `notify digest`
  themselves (`SETUP.md:526-528`).
- **No-code and low-code projects don't fit** (nothing is kept in git), and games, embedded and
  open-source libraries fit only partly (`USE-CASES.md:21-25`).
- **The `docs/` and `docs/work/<id>/` locations are fixed** (`SETUP.md:176-178`).
- **It isn't a language or framework tool**: it detects build and test commands but doesn't provide
  them (`USE-CASES.md:3-6`, `USE-CASES.md:36-47`).
