---
title: Architecture overview
owner: tech-lead
last_reviewed: 2026-12-12
sources: install.sh, bin/oomm.js, template/.oomm/, template/.agents/skills/, template/.github/workflows/oomm.yml, template/AGENTS.md, .github/workflows/release.yml
status: draft
---

# Architecture overview

Oomm is a set of bash scripts, Markdown instructions and a JSON config that an installer copies into a
git repository. There is no server: everything runs on a developer's machine (from an AI tool's hooks,
the git hook, or by hand) or in the repository's CI. `template/` is the product; the root `.oomm/`,
`.agents/`, `.claude/` and `AGENTS.md` are this repository's own installed copy (the root `.oomm/`
differs from `template/.oomm/` only in `config.json`, `generated.txt` and the copied `install.sh`).

## System context

```mermaid
flowchart LR
  person([Person: developer, approver, QA, PO])
  ai[AI coding tools: Claude Code, Copilot, Cursor, Codex, Gemini, Antigravity, Devin, Kiro]
  repo[Project repository with Oomm installed]
  gh[(Git host: GitHub PRs and Actions)]
  rel[(GitHub Releases)]
  npm[(npm registry: oomm-ai-kit)]
  trk[(Tracker: Jira, GitHub Issues, Azure Boards)]
  chat[(Slack / Teams incoming webhooks)]

  person -->|asks in own words, approves| ai
  person -->|git commit, bash .oomm/oomm.sh| repo
  ai -->|hooks run .oomm/hooks/run.sh, assistant runs oomm.sh| repo
  repo -->|push, PR| gh
  gh -->|oomm.yml: PR check, /oomm comments, daily report| repo
  person -->|/oomm approve comment on a PR| gh
  repo -->|install / upgrade download + SHA256SUMS| rel
  person -->|npx oomm-ai-kit| npm
  repo -->|ticket read, comment, status: best effort| trk
  gh -->|digest and change posts| chat
```

| External | How Oomm talks to it | Code |
|----------|----------------------|------|
| AI tools | Each tool's hook config calls `.oomm/hooks/run.sh <flavour> <event>`; instructions via `AGENTS.md` and skills | `template/.oomm/tools.sh:135-313`, `template/.oomm/hooks/run.sh:1-19` |
| git | Every read and write of state; work items are matched to the current branch | `template/.oomm/lib.sh:78`, `template/.oomm/lib.sh:340-350` |
| GitHub | `oomm.yml` jobs: PR check, `/oomm` commands, daily due issue, dashboard | `template/.github/workflows/oomm.yml:30-243` |
| GitHub Releases | `install.sh` downloads `oomm-vX.Y.Z.tar.gz` and `SHA256SUMS` | `install.sh:34-78` |
| npm | `npx oomm-ai-kit` runs the packaged `install.sh` | `bin/oomm.js:8-13`, `package.json:27-35` |
| Trackers | REST over curl, credentials from env only, never blocks | `template/.oomm/tracker.sh:1-16` |
| Slack / Teams | Incoming webhook POST from env `OOMM_SLACK_WEBHOOK` / `OOMM_TEAMS_WEBHOOK` | `template/.oomm/notify.sh:1-5`, `template/.oomm/notify.sh:52-91` |

## Containers

```mermaid
flowchart TB
  subgraph dist[Distribution]
    inst[install.sh]
    npx[bin/oomm.js]
  end
  subgraph proj[Installed in a project]
    agents[AGENTS.md + .agents/skills + .oomm/agents]
    gen[Generated per-tool files: .claude, .codex, .gemini, .cursor, .kiro, .github/hooks, .agents/hooks.json]
    hooks[.oomm/hooks: run.sh, prompt-context, guard-edit, guard-bash, check-on-stop]
    engine[.oomm/oomm.sh engine]
    lib[.oomm/lib.sh shared rules]
    mods[tools.sh, tracker.sh, reports.sh, related.sh, notify.sh, init.sh]
    pre[.oomm/githooks/pre-commit]
    ci[.oomm/ci: oomm-pr-status, oomm-pr-command, oomm-due]
    cfg[(.oomm/config.json)]
    kb[(docs/: work items, registers, living pages)]
    dash[.oomm/dashboard.html]
  end
  npx --> inst
  inst -->|copies template, runs setup| engine
  engine -->|tools sync| gen
  agents -->|source for| gen
  gen -->|tool calls| hooks
  hooks --> lib
  engine --> lib
  engine --> mods
  pre --> lib
  ci --> lib
  ci --> engine
  lib --> cfg
  engine -->|reads, writes| kb
  engine -->|status --html fills| dash
```

| Container | Technology | Responsibility | Code |
|-----------|------------|----------------|------|
| Installer | bash | Install or upgrade into a repo; download and verify a release when run without `template/` next to it | `install.sh:1-255` |
| npx wrapper | Node >= 18 | Run the packaged `install.sh` with bash; default target `.` | `bin/oomm.js:1-22`, `package.json:36-38` |
| Engine | bash + jq | All state changes: `new`, `advance`, `approve`, `reset`, `retier`, `wait`, `expedite`; `find`, `status`, `index`, `drift`, `stale`, `kb new`, `validate`, `upgrade` | `template/.oomm/oomm.sh:1-1319` (dispatch `:1276-1319`) |
| Shared rules | bash | Config reading, tier/phase/gate logic, roster and approver checks, front matter read/write, `edit_allowed` | `template/.oomm/lib.sh:1-566` |
| Tool support | bash | Generate per-tool files, `tools sync/check`, `models`, `route`, `check`, `setup`, `doctor`, `pack` | `template/.oomm/tools.sh:1-638` |
| Tracker | bash + curl | Import tickets, comment and transition on phase changes | `template/.oomm/tracker.sh:1-459` |
| Reports | bash + awk | `metrics` and `audit` from `log.md` rows across branches | `template/.oomm/reports.sh:1-191` |
| Related | bash | Pages and past items sharing code with an item | `template/.oomm/related.sh:1-146` |
| Notify | bash + curl | Slack / Teams digest and change posts | `template/.oomm/notify.sh:1-148` |
| Init | bash | Terminal setup wizard from `init-questions.json` and `presets/` | `template/.oomm/init.sh:1-252` |
| Tool hooks | bash | One adapter for every tool's hook format; prompt context, pre-tool guard, stop check | `template/.oomm/hooks/run.sh:1-152` |
| Git hook | bash | Same rules on every commit | `template/.oomm/githooks/pre-commit:1-71` |
| CI scripts | bash + gh | PR status check, `/oomm` comment commands, daily due issue | `template/.oomm/ci/`, `template/.github/workflows/oomm.yml` |
| Skills and agents | Markdown | Per-phase instructions and subagent definitions (source of generated copies) | `template/.agents/skills/`, `template/.oomm/agents/` |
| Generated tool files | JSON, Markdown, TOML | Each enabled tool's hooks, skills and subagents; listed in `generated.txt` | `template/.oomm/tools.sh:135-313`, `template/.oomm/generated.txt` |
| Config | JSON | Tiers, phases, gates, team, knowledge types, tools, models, tracker | `template/.oomm/config.json` |
| Knowledge base | Markdown + YAML front matter | Work items (`docs/work/`), registers, living pages | `template/docs/` |
| Dashboard | Static HTML + JS | Board page; data injected at `__OOMM_DATA__`, no network | `template/.oomm/dashboard.html:80-81`, `template/.oomm/oomm.sh:649-685` |

Technology:

| Technology | Version / constraint | Where it shows |
|------------|---------------------|----------------|
| bash | 3.2+ (macOS default); no associative arrays | `template/.oomm/lib.sh:3`, `.github/workflows/test.yml:18-21` |
| jq | required by engine and hooks | `template/.oomm/oomm.sh:14`, `template/.oomm/hooks/run.sh:24` |
| git | 2.31+ for `GIT_CONFIG_KEY_n` | `template/.oomm/lib.sh:5-10` |
| awk, sed, date (BSD or GNU) | both flavours handled | `template/.oomm/lib.sh:90`, `template/.oomm/oomm.sh:25` |
| curl | upgrade, release download, tracker, notify | `install.sh:36`, `template/.oomm/lib.sh:182-187` |
| gh CLI | CI comments, GraphQL, attestation verify | `template/.oomm/ci/oomm-pr-status.sh:109-116`, `install.sh:62` |
| Node | >= 18, only for `npx` | `package.json:36-38` |
| GitHub Actions | PR check and release | `template/.github/workflows/oomm.yml`, `.github/workflows/release.yml` |
| shellcheck | required in CI test and release runs | `.github/workflows/test.yml:18-19`, `.github/workflows/release.yml:26-29` |

## Cross-cutting concerns
- **Authentication and authorisation:** no login of its own. Identity is `git config user.name/email`
  (`template/.oomm/lib.sh:80-84`). Who may approve a gate is `team.approvers[phase]` matched against
  the roster (`template/.oomm/lib.sh:279-291`); with no roster (solo mode) anyone may
  (`template/.oomm/lib.sh:281`). Optional: distinct approver (`template/.oomm/lib.sh:242-253`), approvals only
  via PR comments (`template/.oomm/oomm.sh:200-208`), signed approvals
  (`template/.oomm/ci/oomm-pr-status.sh:161-191`). CI takes the roster and scripts from the default
  branch so a PR can't change who may approve (`template/.github/workflows/oomm.yml:74-94`).
- **Configuration and secrets:** settings in `.oomm/config.json`, read through `cfg`
  (`template/.oomm/lib.sh:99-111`); built-in defaults when it is missing or invalid
  (`template/.oomm/lib.sh:39-52`). Secrets only from the environment: tracker tokens
  (`template/.oomm/tracker.sh:9-14`, passed to curl on stdin `:134-147`) and webhooks
  (`template/.oomm/notify.sh:3-4`, passed to curl on stdin `:80-83`). The dashboard strips email addresses
  (`template/.oomm/oomm.sh:664`). PR comment text is untrusted: passed via env and split into words
  only (`template/.github/workflows/oomm.yml:25-27`, `template/.oomm/ci/oomm-pr-command.sh:9`,
  `:32-35`); fork PRs are never written to (`template/.github/workflows/oomm.yml:140`).
- **Logging, metrics, tracing:** no runtime logs. Each work item's history is `log.md`, one row per
  engine change (`template/.oomm/oomm.sh:45-54`), merged with git's union driver
  (`template/.gitattributes:2`). `metrics` and `audit` are computed from those rows
  (`template/.oomm/reports.sh:10-75`).
- **Error handling:** the engine exits 1 with `oomm: <reason>` (`template/.oomm/oomm.sh:13`). Hooks
  block with exit 2 and a message (`template/.oomm/lib.sh:55`). Hooks allow anything they can't parse
  and exit 0 without jq: "a guard rail; git hooks and CI are the backstop"
  (`template/.oomm/hooks/run.sh:19-27`). Tracker and notify failures are warnings only
  (`template/.oomm/tracker.sh:5-7`, `template/.oomm/notify.sh:3-5`).
- **Deployment and environments:** nothing is deployed. Oomm is installed into a repository and
  upgraded from GitHub releases; see [install, upgrade and release](flows/install-upgrade-release.md).
- **bash 3.2 portability:** no associative arrays (`template/.oomm/lib.sh:3`); BSD and GNU `date` both
  tried (`template/.oomm/lib.sh:90`, `template/.oomm/oomm.sh:25`); CI runs every suite on macOS
  `/bin/bash` 3.2 and on Linux (`.github/workflows/test.yml:17-21`). Scripts must keep LF endings
  (`template/.gitattributes:6-9`, checked by `doctor` `template/.oomm/tools.sh:532-534`).
- **quotePath:** `lib.sh` exports `core.quotePath=false` to every git call so non-ASCII file names are
  compared as written, not as quoted strings (`template/.oomm/lib.sh:5-10`); the pre-commit hook
  also passes it explicitly (`template/.oomm/githooks/pre-commit:19`).
- **Generated files:** per-tool files are generated from `AGENTS.md`, `.agents/skills/` and
  `.oomm/agents/` by `tools sync` and listed in `.oomm/generated.txt` (`template/.oomm/tools.sh:347-363`).
  `tools check` regenerates into a temp dir and compares (`template/.oomm/tools.sh:364-383`); the PR
  check fails on a mismatch (`template/.oomm/ci/oomm-pr-status.sh:296-302`).
- **Enforcement in three places:** AI tool pre-tool hooks, the git pre-commit hook and the PR check all
  call the same `edit_allowed` (`template/.oomm/lib.sh:454-507`). See
  [edit guard and PR check](flows/edit-guard-and-pr-check.md).

## Key decisions
No ADRs are recorded in `docs/adr/` yet. Why bash + jq (rather than another runtime) and why state
lives in Markdown front matter rather than a data file: Unknown — ask tech-lead.

Flows: [request to work item](flows/request-to-work-item.md) ·
[gates and approvals](flows/gates-and-approvals.md) ·
[edit guard and PR check](flows/edit-guard-and-pr-check.md) ·
[install, upgrade and release](flows/install-upgrade-release.md) ·
[data model](data-model.md)
