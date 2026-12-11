---
title: Data model
owner: tech-lead
last_reviewed: 2026-12-10
sources: template/.oomm/config.json, template/.oomm/lib.sh, template/.oomm/oomm.sh, template/docs/work/_templates/, template/docs/adr/_template.md, template/docs/known-issues/_template.md, template/docs/improvements/_template.md, template/.oomm/hooks/guard-edit.sh
status: draft
---

# Data model

There is no database. All state is text in the repository: one JSON config and Markdown files with
YAML-style front matter, versioned by git. Front matter is read by `fm` (flat `key: value` only, first
`---` block, trailing ` # comment` and quotes stripped; `template/.oomm/lib.sh:295-308`) and written
by `fm_set` (adds the key if missing; `template/.oomm/lib.sh:311-328`).

```mermaid
erDiagram
  CONFIG ||--|{ TIER : "process.tiers"
  TIER }|--|{ PHASE : "ordered phases"
  CONFIG ||--o{ GATE : "process.gates"
  GATE ||--|| PHASE : "is a phase with a document"
  CONFIG ||--o{ MEMBER : "team.members"
  MEMBER }o--|{ ROLE : holds
  GATE }o--o{ ROLE : "team.approvers"
  PHASE }o--o| ROLE : "team.phase_owners"
  CONFIG ||--o{ KNOWLEDGE_TYPE : "knowledge.types"
  WORK_ITEM }o--|| TIER : tier
  WORK_ITEM ||--|{ LOG_ROW : "log.md"
  WORK_ITEM ||--o{ PHASE_DOCUMENT : "one per finished phase"
  WORK_ITEM ||--o{ APPROVAL : "gate fields in work.md"
  APPROVAL }o--|| GATE : for
  APPROVAL ||--|| LOG_ROW : "Approved by row"
  WORK_ITEM }o--o| WORK_ITEM : parent
  KNOWLEDGE_TYPE ||--o{ REGISTER_ENTRY : "kb new"
  REGISTER_ENTRY }o--o| WORK_ITEM : work_item
  KNOWLEDGE_PAGE }o--o{ WORK_ITEM : "shares code via sources"

  CONFIG {
    int oomm_version "settings format"
    string initialized "false, auto or true"
    string team_mode "solo or team"
    bool approvals_via_pr
    bool require_distinct_approver
    bool require_signed_approvals
    list expedite_tiers
    map path_rules "tier to path regex"
    list tools_enabled
  }
  MEMBER {
    string name
    string email "matched first"
    string github "for PR comments"
    string slack "for notify mentions"
    list roles
  }
  WORK_ITEM {
    string id PK "folder name docs/work/id"
    string title
    string tier FK
    string branch
    string phase "a tier phase or done"
    string parent
    string ticket
    string requested_by
    string owner
    string waiting_on
    date created
    bool expedited
    string expedite_confirmed_by
    string retiered_by
  }
  APPROVAL {
    bool gate_approved "e.g. impl_plan_approved"
    string gate_approved_by "who, via where, on date"
  }
  LOG_ROW {
    string when_utc
    string phase
    string note
    string who
  }
  PHASE_DOCUMENT {
    string file "e.g. spec.md, implementation-plan.md"
  }
  REGISTER_ENTRY {
    string id PK "YYYY-MM-DD-slug"
    string title
    string status
    string owner
    date created
    string work_item
    string sources
  }
  KNOWLEDGE_PAGE {
    string title
    string owner
    date last_reviewed
    string sources "comma-separated path prefixes"
    string status "draft or current"
  }
```

| Entity | Purpose | Owner (service) | Written / parsed | Personal data? | Retention |
|--------|---------|-----------------|------------------|----------------|-----------|
| Config (`.oomm/config.json`) | Tiers and their ordered phases, gates, path rules, team roster, approvers, phase owners, knowledge types, tools, models, tracker, notify | `oomm-init` / `init.sh`, `detect --write`, `tools`/`models` commands | Read by `cfg` (`template/.oomm/lib.sh:99-111`; defaults `:39-52`); validated by `validate` (`template/.oomm/oomm.sh:1023-1111`); written by `detect` (`template/.oomm/oomm.sh:801-911`), `tools enable` (`template/.oomm/tools.sh:329-346`), `models_write` (`template/.oomm/tools.sh:404-412`) | Yes: member names, emails, GitHub and Slack handles | Git history |
| Tier / phase / gate | A tier is an ordered list of phases (from `ALL_PHASES`); a gate is a phase whose document needs an approval | config | Phase order `template/.oomm/lib.sh:28`; `tier_phases` `:114-119`; document per phase `output_of` `:130-136`; flag name `gate_flag` (`-` becomes `_`, plus `_approved`) `:138-140` | No | Git history |
| Member and role | Who is at the keyboard and what they may approve | config `team` | `me` from git config `template/.oomm/lib.sh:80-84`; `member_roles` `:257-264`; `approver_problem` `:279-291`; GitHub login to member `gh_approver` `:202-207` | Yes | Git history |
| Work item (`docs/work/<id>/work.md`) | One piece of work: state in front matter, plus *Context and decisions* and *Handoff* sections | `oomm.sh` engine | Created from `template/docs/work/_templates/work.md` by `new` (`template/.oomm/oomm.sh:81-130`); fields changed by `advance`, `approve`, `reset`, `retier`, `wait`, `take`, `expedite` (`template/.oomm/oomm.sh:133-383`); listed per branch by `work_items` (`template/.oomm/lib.sh:340-350`) | Yes: `requested_by`, `owner`, approvers as `Name <email>` | Git history; never edited after `done` by convention |
| Protected fields | `phase`, `tier`, `retiered_by`, `*_approved`, `*_approved_by`, `expedited`, `expedite_confirmed_by` change only through the engine | `oomm.sh` | Edit hook refuses new lines matching them, in a `work.md` of any letter case or folded spelling and through symlinks (`template/.oomm/hooks/guard-edit.sh:24-52`); shell writes to `work.md` refused in any letter case, through a glob, a symlink, another spelling (`wor\k.md`, `$'work.md'`, `$"work.md"`, or one the file system folds: U+212A for `k`, U+017F for `s` on APFS, also before the file exists, in both guards), a `cp`/`mv` into the item's folder, a link, a patch, a stash (pop, apply and push), `git rm`, `git clean`, `git reset --hard`, `find -delete`/`-exec`, a readable shell `-c` string or a heredoc fed to a shell, and a name made when the command runs that could be a `work.md` (a variable, `$(…)`, `xargs` input), and an item folder can't be removed, replaced or created from the shell (`template/.oomm/hooks/guard-bash.sh:2018-2407`); pre-commit refuses hand approvals and tier changes (`template/.oomm/githooks/pre-commit:21-51`) | — | — |
| Approval | `<gate>_approved: true` plus `<gate>_approved_by: Name <email>[ via where] on YYYY-MM-DD`, and a log row `Approved by … : "<quote>"` | `oomm.sh approve` | Written `template/.oomm/oomm.sh:241-249`; expedited form `EXPEDITED by … to be confirmed` `:353`; parsed in CI by `by_who` / `by_via` (`template/.oomm/ci/oomm-pr-status.sh:193-194`) | Yes | Git history |
| Log row (`log.md`) | Append-only history, columns When (UTC), Phase, Note, Who | `oomm.sh` | Written by `log_row` (`template/.oomm/oomm.sh:45-54`, header from `template/docs/work/_templates/log.md`); last activity `template/.oomm/lib.sh:334-337`; events for metrics/audit `template/.oomm/reports.sh:10-59`; merged with `merge=union` (`template/.gitattributes:2`) | Yes: `Who` is `Name <email>` | Git history |
| Phase document | The output of a phase (`requirement.md`, `spec.md`, `plan.md`, `implementation-plan.md`, …) in the item folder | skills | Existence required by `advance_once` (`template/.oomm/oomm.sh:139-140`) and by the stop check for every earlier phase (`template/.oomm/hooks/check-on-stop.sh:49-54`) | Possibly | Git history |
| Ticket snapshot (`ticket.md`) | Copy of a tracker ticket at import | `tracker.sh` | `tracker_write_snapshot` (`template/.oomm/tracker.sh:226-252`) | Possibly | Git history |
| Knowledge type | Register or page kind: `folder`, `dated`, index `columns`, `about` | config `knowledge.types` | `kb_types` (`template/.oomm/oomm.sh:916-918`) | No | Git history |
| Register entry (ADR, known issue, improvement) | One file per entry, `YYYY-MM-DD-slug.md` | `oomm.sh kb new` | Created `template/.oomm/oomm.sh:998-1020`; indexed into the folder README by `index` `:920-947`; open counts by status `count_open` `:770-779`. Front matter per type: `template/docs/adr/_template.md:1-9`, `template/docs/known-issues/_template.md:1-11`, `template/docs/improvements/_template.md:1-11` | `owner` only | Git history |
| Knowledge page | Living page with `title`, `owner`, `last_reviewed`, `sources`, `status` | page owner role | Listed by `kb_pages` (`template/.oomm/oomm.sh:949`); `sources` matched as path prefixes by `drift` (`:951-973`), `stale` (`:975-996`) and `related` (`template/.oomm/related.sh:56-75`) | No | Git history |
| Items cache (`<git-common-dir>/oomm-items.tsv`) | Every item on every branch, for prompt matching; not committed | `oomm.sh items` | Written `template/.oomm/oomm.sh:596-616` from `collect_items` (`:530-569`); refreshed in the background when older than 10 minutes (`template/.oomm/hooks/prompt-context.sh:60-65`) | Owner names (emails stripped) | Overwritten on refresh |
| Generated file list (`.oomm/generated.txt`) | Paths `tools sync` owns | `tools.sh` | Written `template/.oomm/tools.sh:353-361` | No | Git history |

Retention: nothing in the code deletes records; everything lives as long as the git history. Whether
personal data in work items needs a retention rule: Unknown — ask tech-lead.

## Migrations
- **Settings format:** `oomm_version` in `config.json`. `install.sh --upgrade` refuses a project whose
  format is newer than the release (`install.sh:102-107`) and adds new top-level sections and new
  `models` entries without changing existing ones (`install.sh:176-194`).
- **Work item fields:** no migration step. New gate fields are added on first write, because `fm_set`
  appends a missing key (`template/.oomm/lib.sh:317`), and a missing field reads as empty.
- **From other frameworks:** `oomm.sh migrate` turns Spec Kit, Kiro and BMAD work into work items
  without carrying approvals over (`template/.oomm/oomm.sh:385-388`, `:456`).
