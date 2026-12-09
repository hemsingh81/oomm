# Oomm: an AI development process for any AI coding tool

Oomm turns a repository into a place where product owners, business analysts, developers, QA and
DevOps work with their AI assistants through one shared process and one shared memory, whichever
assistant each person uses (Claude Code, GitHub Copilot, Cursor, OpenAI Codex, Gemini, Antigravity,
Devin/Windsurf, Kiro, JetBrains Junie, Zed and more):

- **A full engineering lifecycle**, from business idea to production and back. The assistant follows it
  automatically whenever anyone asks for work, with approval gates that people control.
- **A team knowledge base** in `docs/`: architecture, flows, data model, APIs, decisions, known issues,
  improvements and runbooks. It is kept in step with the code by the process itself.
- **Three reserved commands**; everything else is plain language. Nobody needs to learn the process:
  a QA engineer says "let's test the invoice export" and the assistant finds that work item (on whatever
  branch it lives), sees where it is, and tests it; a developer says "let's implement the payment
  reminders" and the assistant continues that item from its current stage.

```
 DISCOVER       DEFINE             DESIGN                         BUILD       VERIFY                SHIP               OPERATE   LEARN
 discovery ⛔ → requirement →      plan ⛔ → breakdown ⛔ →        implement → review → security →   release ⛔ → deploy → monitor → outcome → retro
 spike          spec ⛔                     impl-plan ⛔                       qa
                                                                     ⛔ = waits for approval · every stage can be switched on or off
```

## Install (2 minutes)

From the top-level folder of your repository:

```bash
curl -fsSL https://raw.githubusercontent.com/hemsingh81/oomm/main/install.sh | bash -s -- .                        # every supported AI tool
curl -fsSL https://raw.githubusercontent.com/hemsingh81/oomm/main/install.sh | bash -s -- . --tools claude         # only Claude Code
```

Or, with Node.js: `npx oomm-ai-kit [--tools …]` installs into the current folder from the npm package
(`npx oomm-ai-kit@<version>` pins one; `npx oomm-ai-kit --upgrade` upgrades). Either way you still need bash, git and jq.

That downloads the latest release (`OOMM_VERSION=vX.Y.Z` before `bash` pins one) and installs it only if its
archive matches the release's `SHA256SUMS`. From a clone of Oomm instead: `./install.sh /path/to/your-repo
[--tools …]`. `oomm.sh upgrade` downloads releases the same way, using the installer committed in your project.

### Installing with verification

The one-line install trusts the script it downloads from `main`. To check everything yourself first, download
a release, check its checksum and its [attestation](https://docs.github.com/en/actions/security-for-github-actions/using-artifact-attestations)
(proof that this repository's release workflow built it from the tag), then run its installer:

```bash
v=vX.Y.Z   # the release you want (github.com/hemsingh81/oomm/releases)
curl -fsSLO "https://github.com/hemsingh81/oomm/releases/download/$v/oomm-$v.tar.gz"
curl -fsSLO "https://github.com/hemsingh81/oomm/releases/download/$v/SHA256SUMS"
sha256sum -c SHA256SUMS            # macOS: shasum -a 256 -c SHA256SUMS
gh attestation verify "oomm-$v.tar.gz" --repo hemsingh81/oomm
tar -xzf "oomm-$v.tar.gz" && "./oomm-${v#v}/install.sh" /path/to/your-repo
```

`OOMM_REQUIRE_ATTESTATION=1` makes the one-line install and `oomm.sh upgrade` check the attestation too (it
needs `gh`, logged in). Releases from before checksums were published (v1.1.1 and older) install only with
`OOMM_ALLOW_UNVERIFIED=1`. What the checks prove: the archive is the one the release workflow built and
published. They can't protect against someone who controls this repository and its workflows.

The installer copies Oomm in without overwriting anything: an existing `AGENTS.md`, `CLAUDE.md`,
`.gitattributes` or tool settings file is merged (Oomm's part goes between markers), and anything else
that already exists is left alone. Then it runs `oomm.sh setup`: it installs the git hook for this
clone, writes each chosen tool's files and checks the prerequisites (`git`, `bash` 3.2+ and `jq`; on
Windows, Git Bash or WSL). Commit everything it added in one commit. Each teammate runs
`bash .oomm/oomm.sh setup` once in their own clone.

Tool ids: `claude`, `copilot`, `cursor`, `codex`, `gemini`, `antigravity`, `devin` (Devin Desktop and
Windsurf), `kiro`. JetBrains Junie and AI Assistant, Zed, Cline, OpenCode, Amp, goose and Aider need no
files of their own: they read `AGENTS.md` and `.agents/skills/`. Change the list at any time with
`oomm-init tools` or `oomm.sh tools enable|disable`. **What works in which tool, and the one-time step
each tool needs (trusting the folder, for example): `template/.oomm/TOOLS.md`.**

Without the installer, copy `template/` into the repository root and run `bash .oomm/oomm.sh setup`.

### Coming from another framework

If the project already used Spec Kit, Kiro, BMAD, or rule files for Cursor, Windsurf, Cline or Aider,
`bash .oomm/oomm.sh migrate` lists what it would bring in, and `migrate --write` does it:

| Found | Becomes |
|-------|---------|
| Spec Kit `specs/<feature>/` | a feature: `spec.md` → `spec.md`; `plan.md`, `research.md`, `data-model.md`, `quickstart.md` → `plan.md`; `tasks.md` → `implementation-plan.md` |
| Kiro `.kiro/specs/<feature>/` | a feature (a bug if it has `bugfix.md`): `requirements.md` → `requirement.md`; `design.md` → `plan.md`; `tasks.md` → `implementation-plan.md` |
| BMAD `docs/prd.md`, `docs/stories/*.md` | an initiative (brief → `discovery.md`, PRD → `requirement.md`, architecture → `plan.md`) and a feature per story under it |
| `.cursorrules`, `.cursor/rules/`, `.windsurfrules`, `.windsurf/rules/`, `.clinerules`, `memory-bank/`, `.kiro/steering/`, `.specify/memory/constitution.md`, `CONVENTIONS.md` | a copy in `docs/engineering/imported/`, linked from `docs/engineering/standards.md` |

`--tier <tier>` imports the features as another kind of work. **Approvals aren't carried over:** each item
starts at its tier's first phase with the imported documents in place, and moves on only as people approve
each gate (`approve --by … --via "migrated from Spec Kit"` when the approval was given before). The
originals stay where they are; delete them once the team has moved over. Running it again skips what was
already imported. `oomm-init` offers this when it finds such files.
**Upgrading.** `oomm.sh doctor` and the daily *work needing attention* issue mention a newer release when
there is one (`"updates": {"check": false}` in `.oomm/config.json` turns that off; `updates.source` points
at a fork). `bash .oomm/oomm.sh upgrade [<version>]` downloads it, shows the changelog since your version,
replaces the engine, skills and templates (anything under `.oomm/` except `config.json`, the `oomm-*`
skills, `docs/work/_templates/` and `.github/workflows/oomm.yml`), and keeps your configuration, docs and
instructions. New settings are added with their defaults. Review the diff, commit it, and teammates get it
with their next pull. From a clone of Oomm, `./install.sh /path/to/your-repo --upgrade` does the same.

Then set up the process, in a terminal or in your AI tool, or just start working.

**In a terminal:** a first install at a terminal asks *Set up the process now?* and, on a yes, runs
`bash .oomm/oomm.sh init`. It needs no AI tool. It shows what it found in the repository and offers the
recommended setup, asking only for a one-line description, solo or team (a team then gives its roles and
members) and the AI tools you use; *Walk me through each part* also asks about the project, the process
preset, commits, releases and approvals, models and the tracker. Every question has a recommended answer
that Enter takes. It saves nothing until the settings validate and you say yes. Run it again to change a
part (`init --section team`); the sections are `project`, `process`, `team`, `delivery` and `integrations`.

The installer only offers it for a project that isn't set up yet, and never without a terminal (CI, a pipe,
`--upgrade`): the settings belong to the repository, so teammates get them with `git pull` and only run
`oomm.sh setup`. `--no-init` skips the offer. For scripts, `init --defaults` takes every recommended answer,
`--set <question>=<answer>` answers one (for example `--set preset=strict`), and the installer's `--init`
runs it with answers from standard input. The questions are in `.oomm/init-questions.json`, which
`oomm-init` uses too, so both end up with the same settings.

**In your AI tool:** type **`oomm-init`**. It asks the same questions and can do what a terminal can't:
draft the description from the README, turn single stages on or off, change approvers and commands, set
up code owners and the knowledge base.

**Zero setup:** on the first prompt in a repository, Oomm runs `oomm.sh detect --write`: it finds
the build, test, lint, coverage and security commands (package.json, Makefile, pyproject, go.mod,
Cargo, .NET, Maven, Gradle…), the default branch and the project name, and saves them with the
recommended Standard process in solo mode. The assistant mentions once that `oomm-init` customises it.

`oomm-init` reads the repository first (name, stack, commands, CI, branches, contributors, existing
docs), then offers a **one-question fast path** ("use the recommended setup"; a team then only lists
its members and roles), or walks through each part, every question with a recommended answer:

| Section | It asks |
|---------|---------|
| Project | name, type, new or existing code, one-line description |
| Stages | a preset (Lightweight, Standard, Strict, Custom), then which kinds of work, stages and approval gates are on |
| Team | solo or team; roles; members, their roles and GitHub handles; who approves what; code owners for docs |
| Commands | confirms the detected build, test, lint, coverage and security-scan commands; coverage minimum |
| Release | who commits, versioning, release model, whether the AI may deploy, where post-merge records go, the GitHub workflow |
| AI tools | which assistants the team uses (detected from the repository); writes each one's files |
| Integrations | tracker (Jira, GitHub Issues, Azure Boards), project, which phases move the ticket's status; dashboards, logs, alerts |
| Knowledge base | document types and their folders (keep the defaults or add your own); keep or move existing docs; document the existing system now |

It writes `.oomm/config.json`, the project header in `AGENTS.md`, `CODEOWNERS` if chosen, and
a row in `docs/process-changes.md`, then validates everything. Run it again at any time to change
anything: `oomm-init` (it shows the current setup and asks what to change), or jump straight to a part
with `oomm-init stages`, `oomm-init team`, `oomm-init commands`, `oomm-init tools`,
`oomm-init models` or `oomm-init docs`. Commit the result so the whole team gets the same process.

### One file for the whole process

`.oomm/config.json` holds the entire lifecycle, and `bash .oomm/oomm.sh process` prints it on one page:

| Section | What it decides |
|---------|-----------------|
| `process` | The stages of each kind of work (`tiers`), which stages wait for approval (`gates`), which tiers may be expedited, whether approvals must come from pull request comments (`approvals_via_pr`), from someone who didn't change the document (`require_distinct_approver`) and in commits the approver signed (`require_signed_approvals`), and the size above which a trivial change gets a warning (`trivial_max_lines`) |
| `team` | `roles`, the `members` (name, email, GitHub handle, optional Slack member ID, and one **or several** roles each), who may approve each gate (`approvers`) and who usually does each stage (`phase_owners`) |
| `knowledge` | The **document types** (`types`): for each, its folder under `docs/`, whether file names are dated, the columns of its index, and what it's for. Also when a page counts as stale |
| `commands` | Build, test, lint, coverage and security-scan commands |
| `source_control`, `release` | Branch names, commit rules, what the AI may commit or deploy, environments, the watch window |
| `tracker`, `tools`, `models`, `observability`, `updates` | The ticket tracker, the AI tools, the model for each kind of work, dashboards, update checks |
| `dashboard`, `notify` | Whether the team dashboard is published to GitHub Pages; whether the daily and per-push Slack / Teams messages are sent (`digest`, `changes`) |

A person with several roles holds all of them. For example, a QA engineer who also writes code can have
`"roles": ["qa", "developer"]`: they may approve whatever either role may approve, and the handoff
doesn't stop them at a stage either role owns.

To add a kind of document, such as RFCs, add a type and its template:

```json
"knowledge": {
  "types": {
    "rfc": { "folder": "rfc", "dated": true, "columns": ["status"], "about": "a proposal to discuss" }
  }
}
```

Then create `docs/rfc/_template.md`. `oomm.sh kb new rfc "Event bus"` creates
`docs/rfc/YYYY-MM-DD-event-bus.md` and updates the index in `docs/rfc/README.md`. Moving a type's folder
works the same way. The locations of the knowledge base (`docs/`) and of work items (`docs/work/<id>/`)
are fixed, because the hooks, checks and skills all rely on them.

### Approvals you can rely on

- **The pull request check uses the default branch's rules.** It reads the whole configuration (gates,
  stages, roster, approvers, the bots it skips) and its own scripts from the default branch, so a pull
  request can't switch off a gate or add an approver to let itself through. A process change takes effect
  once it's merged.
- **The release approval is the approval to merge.** A pull request that changes code fails the check until
  each of its work items with a release gate has the release approved, and fails again if code changes in a
  later commit (the code freeze, checked for every commit, `--no-verify` included). Merging the default
  branch in doesn't count as a change. So commit the code before the release approval: `approve` refuses
  while code is uncommitted. Teams that merge before releasing can switch the release gate off
  (`oomm-init stages`); a work item without a release gate is then held to the code it had when it was
  closed (moved to done, which also needs the code committed).
- **Four eyes** (`process.require_distinct_approver`, on in the Strict preset): nobody who changed a stage's
  document may approve it. "Changed" means they authored a commit to it, or have uncommitted changes to it
  at their keyboard. Both `approve` and the pull request check apply it. It needs at least two people who
  may approve each gate.
- **Approvals only from pull request comments** (`process.approvals_via_pr`, on in the Strict preset, GitHub
  only): see *Limitations*.
- **Signed approvals** (`process.require_signed_approvals`): for teams that record approvals from the
  terminal or the AI tool. Git lets anyone type any name and email, but not sign with someone else's key, so
  the pull request check accepts a new approval only when the commit that recorded it is signed by the
  approver, or the approver commented `/oomm approve <stage>` on the pull request. An approval relayed with
  `--via` (given in Slack or a call) therefore needs that comment. See [Signed approvals](#signed-approvals).
- **A large trivial change** gets a warning on its pull request when it changes more than
  `process.trivial_max_lines` lines of code (default 50; 0 turns it off). Trivial is for changes with no
  behaviour change; a warning, not a failure, because a long copy change is still trivial.

### Signed approvals

Each approver sets up commit signing once, in their own clone, with their own key, then records their
approvals themselves (`oomm.sh approve … --quote "…"`, then commit):

```bash
git config user.signingkey ~/.ssh/id_ed25519.pub
git config gpg.format ssh
git config commit.gpgsign true
```

- **On GitHub:** each approver adds the same key to their account as a **signing key** (Settings, SSH and
  GPG keys), and the roster has their GitHub handle (`team.members[].github`). The check asks GitHub
  whether each approval commit is *Verified* and committed by that account. GPG keys work the same way.
- **Elsewhere** (GitLab, Azure DevOps, Bitbucket, or to not rely on GitHub): put the approvers' public keys
  in `.oomm/allowed_signers` on the default branch, one line each (`email ssh-ed25519 AAAA…`, git's
  format), and the check verifies signatures with git itself. A pull request can't add itself a key: the
  file is read from the default branch.
- `oomm.sh doctor` says whether signing is set up in a clone, and the pre-commit hook warns when an
  approval is about to be committed unsigned.
- A squash or rebase merge done by GitHub keeps the check's result: the check runs on the pull request's
  own commits, before the merge.

### Your own additions to the skills

Put the team's own rules for a skill in `.oomm/custom/<skill>.md`, for example `oomm-review.md` with
"also check that every new SQL query has an index". Assistants read it after the skill and follow it where
the two differ; every prompt names the skills that have additions, and `oomm.sh pack` includes them.
`oomm.sh upgrade` replaces Oomm's own skills but never your files there.

## Daily use

| Type | For |
|------|-----|
| `oomm-init` | Set up or change the process |
| `oomm-status` | Team board: every work item on every branch, what's waiting on whom, what needs you |
| `oomm-sync` | Bring the docs back in line with the code; `oomm-sync bootstrap` documents an existing system |

Reports and messages, for anyone (in the AI tool, ask in your own words, such as "how long do approvals
take?" or "who approved what this quarter?"):

| Command | For |
|---------|-----|
| `oomm.sh status --html <file>` | [The team dashboard](#the-team-dashboard): the board as one web page |
| `oomm.sh related <id>` | [Related context](#related-context): docs pages and past work items that share an item's code |
| `oomm.sh metrics` | [Delivery metrics](#delivery-metrics): cycle time, waiting for approval, time per stage, rework |
| `oomm.sh audit` | [Approvals audit](#approvals-audit): who approved what, when and in what words (Markdown, CSV, JSON) |
| `oomm.sh notify` | [Slack and Teams messages](#slack-and-teams-messages): what waits on whom |
| `oomm.sh init` | [Set up or change the process in a terminal](#install-2-minutes), without an AI tool |

These words are reserved: they are routed before the assistant reads anything else. Everything else is
plain language, for example "we want customers to export invoices", "let's test the invoice export",
"let's implement the reminders", "fix the login timeout", "approve the spec for ABC-12", "how does
checkout work?", "log a known issue: …", "pick up ABC-9", "prod is down".

### How plain language becomes the right action
1. **The prompt hook** (or, in tools without one, `oomm.sh route`, which `AGENTS.md` makes the
   assistant run first) adds facts to every prompt: who is at the keyboard and their roles, the work item
   the prompt may be about (matched by id or title words against a cache of every branch's items), what
   kind of request it looks like (question, start work, continue, test, review, approve, deploy,
   incident, or a report relayed from another agent, which is never taken as an approval), and the state of the current branch.
2. **`AGENTS.md`** maps each kind of request to a skill, and has an *out-of-phase rule*: asked to test
   something still in implement, the assistant says where it is and offers an ad-hoc test now rather than
   skipping stages or refusing.
3. **Skills** have descriptions written in the words people use ("let's test…", "is it ready to
   ship?"), and intake always searches for existing work first, so work is continued, not duplicated.
   Work already in progress on a branch without a work item is **adopted**: the assistant writes the missing
   documents after the fact and gets them approved.
4. **Hooks enforce the rest** whatever the assistant decides: no code changes (by edit or shell) without
   the approvals, no finishing with inconsistent records or an unwritten handoff. The git pre-commit
   hook and the pull request check apply the same rules to every commit, from any tool or person.

`.oomm/evals/run-routing-evals.sh` checks step 1 against `evals/routing.tsv`, a list of real
phrasings with the expected intent and work item. Add a row whenever something is misrouted.

## Tracker: Jira, GitHub Issues, Azure Boards

Oomm keeps the process in the repository. The tracker is still where the rest of the company follows the work,
so the engine keeps the two connected. Set it up with `oomm-init` (or `tracker` in `.oomm/config.json`):

```json
"tracker": {
  "type": "jira",                              // jira | github | azure | none
  "url": "https://acme.atlassian.net",         // Jira site · Azure organisation · GitHub Enterprise API (else empty)
  "project_key": "ABC",                        // Jira project · Azure project name · GitHub owner/repo (empty: origin)
  "comments": true,                            // comment on the ticket as the work item moves
  "statuses": { "implement": "In Progress", "qa": "In QA", "done": "Done" },  // optional; GitHub: open, closed, label:<name>
  "types": { "Story": "feature" }              // optional; overrides the default issue type → tier mapping
}
```

- **Ticket → work item.** "Pick up ABC-123" makes the assistant run `oomm.sh import ABC-123`: the title comes from
  the ticket, the tier from its type (Bug → bug, Story/Task → feature, Epic → initiative, Spike → spike, Incident →
  hotfix; the assistant says which tier it chose and why), and the ticket is saved as `docs/work/ABC-123/ticket.md`
  for the requirement phase. An item whose id is a ticket key (`ABC-123`, `GH-12`, `AB-5`) is linked automatically;
  `oomm.sh tracker link <id> <ticket>` links any other.
- **Work item → ticket.** Creating, advancing, approving (with the approver's words), resetting and expediting an
  item post a short comment to its ticket, and the phases mapped in `statuses` move the ticket's status (Jira
  through its workflow transitions). The work item stays the record: a ticket moved by hand changes nothing in
  the repository.
- **Never blocking.** A tracker that is down, slow (15 s limit; after one failure the rest of the command skips it)
  or refusing the token prints a `tracker:` warning, and the work item moves anyway. `oomm.sh tracker sync <id>`
  posts the current state again.
- **Credentials** come only from each person's environment, never from files: Jira `JIRA_API_TOKEN` (+ `JIRA_EMAIL`
  on Jira Cloud; without it the token is used as a Data Center personal access token), GitHub `GH_TOKEN` or the
  `gh` login, Azure `AZURE_DEVOPS_PAT`. They are handed to curl on its standard input, so they don't show in the
  process list. `oomm.sh tracker check` tests the connection; `oomm.sh doctor` says whether a token is set.
  For approvals given as `/oomm approve` pull request comments, add the same names as repository secrets.
- `OOMM_TRACKER=off` turns the tracker off for one shell (offline work).

## Kinds of work (tiers)

`oomm-intake` picks the tier for each request and says why; the user can override it with `oomm.sh retier`.
The item then restarts at the new tier's first phase with no approvals, and a tier that skips approval gates
the old one had needs someone who may approve them (with `approvals_via_pr`, a `/oomm retier <tier>` comment
on the pull request). The tier can't be edited by hand: the tool hooks, the pre-commit hook and the pull
request check all refuse it. Standard preset:

| Tier | When | Stages |
|------|------|--------|
| initiative | business idea, epic, several features | discovery ⛔ → requirement (PRD) → plan ⛔ → breakdown ⛔ → delivery → outcome → retro |
| feature | new or changed behaviour | requirement → spec ⛔ → plan ⛔ → impl-plan ⛔ → implement → review → security → qa → release ⛔ → deploy → monitor → retro |
| bug / tech | wrong behaviour / refactor, upgrade, infrastructure | as feature, without spec |
| hotfix | production broken now | requirement → plan ⛔ → implement → review → security → qa → release ⛔ → deploy → monitor → retro (postmortem) |
| spike | answer a question first | requirement → spike |
| test | automated tests only (QA); may change only test files | requirement → implement → review → qa |
| trivial | no behaviour change | implement → review → release ⛔ |

**Expedite:** in a production emergency an approver can let a hotfix start before its plan is approved
(`oomm.sh expedite`, with their words recorded). Review, QA and release still apply, and the item can't
close until an approver confirms after the fact. With `approvals_via_pr`, its pull request can't merge until
an approver comments `/oomm confirm-expedite` on it.

Lightweight and Strict presets are in `.oomm/presets/`. Any stage or gate can be switched off
with `oomm-init stages`, within safe limits (code always gets implement and review).

## How the team stays in sync

The problem: each person's context lives in their own head and their own AI session. Decisions made
in chat, why a design was chosen, what's half-done on someone's branch, what's broken: all invisible to
everyone else, and documentation drifts from the code. Oomm's answer has nine parts:

| # | Principle | How it works |
|---|-----------|--------------|
| 1 | **The repository is the memory, not the chat** | Every decision made in conversation is written to the work item's *Context and decisions* table or an ADR. A new session, or a new person, starts from the files. |
| 2 | **Work is visible across branches** | `oomm-status` reads `docs/work/*/work.md` from every local and remote branch, so you see teammates' work in progress (stage, owner, what it's waiting on) as soon as they push, without merging. |
| 3 | **Explicit handoffs** | Each stage has a usual owner role. When work passes to someone else, the engine prints STOP, the assistant rewrites the item's *Handoff* (state, next step, open questions, warnings; the stop hook and `oomm.sh check` refuse to finish while it's a placeholder) and records `waiting_on`. `oomm-status` shows each person what needs them and what's overdue. `oomm.sh take` picks an item up. |
| 4 | **Approvals by role, recorded with the approver's words** | `oomm.sh approve` needs `--quote` (what the approver said), checks them against the roster in team mode (`spec` → product owner or BA, `plan` → tech lead…) and records who, how ("via Slack"), when and their words. On GitHub, approvers who never open an AI tool comment `/oomm approve spec` on the pull request; the roster is read from the default branch, so a PR can't grant itself approvers. Optional CODEOWNERS adds PR review by owners. |
| 5 | **One place for each kind of knowledge** | `docs/README.md` is the map: product overview, glossary, features, architecture and flows (Mermaid diagrams), data model, APIs, ADRs, known issues, improvements, runbooks, test strategy, standards, each with an owner role. |
| 6 | **Docs change in the same PR as the code** | The plan lists the pages affected (*Knowledge base impact*), implement updates them, the reviewer and `oomm.sh drift` check them, release confirms. Lasting knowledge is promoted from work items (history) into living pages (current truth). |
| 7 | **Drift is detected, not hoped against** | Each living page declares the code it describes (`sources`) and when it was last checked (`last_reviewed`). `oomm.sh drift` flags pages whose code changed on a branch without the page changing; `oomm.sh stale` flags pages whose code changed since review. `oomm-sync` fixes them. |
| 8 | **No merge conflicts in shared records** | ADRs, known issues and improvements are one file each (`YYYY-MM-DD-slug.md`); index tables are generated (`oomm.sh index`). Each work item's history is in `log.md`, which git merges with the union driver (`.gitattributes`), so rows added on two branches never conflict. Post-merge records (deploy, monitor, retro) go on short `oomm/<id>-<phase>` branches or straight to the default branch, as configured. |
| 9 | **Nothing falls through the cracks** | `oomm.sh status --due` lists deployments not confirmed, watch windows that ended, items waiting or idle for days; on GitHub a daily issue carries the same list. |

Process changes themselves are logged in `docs/process-changes.md`, so the team knows when and why the
way of working changed.

### The team dashboard

For people who don't use a terminal, `bash .oomm/oomm.sh status --html board.html` writes the board as one
web page. It shows each item's stage and progress, who it's waiting on, its approvals, what's overdue, and
the open known issues and improvements, with search and filters by person and kind of work. It loads
nothing from the internet and contains names but no email addresses.

On GitHub the workflow builds it every weekday morning (and when run by hand from the Actions tab) and keeps
it as the **oomm-dashboard** download on the run, visible only to people who can see the repository. To
publish it as a web page, set `"dashboard": {"pages": true}` in `.oomm/config.json` and choose
**GitHub Actions** as the source under Settings, Pages. On most GitHub plans a Pages site is public even
for a private repository, so do this only if anyone may see your work items' titles.

### Slack and Teams messages

Oomm can tell the team in Slack or Microsoft Teams what's waiting on whom:

- **Every weekday morning:** one message listing every work item that waits on someone or is overdue, with
  who it waits on.
- **On each push to a pull request:** what the push changed, such as "DUE-1 now waits on tech-lead: review
  (Ben Okafor)" or "plan approved by Ben Okafor".

To turn it on, create an incoming webhook and add its address as a repository secret:
- **Slack:** a Slack app with *Incoming Webhooks*, as the secret `OOMM_SLACK_WEBHOOK`.
- **Teams:** a Teams *Workflows* webhook ("Post to a channel when a webhook request is received"), as the
  secret `OOMM_TEAMS_WEBHOOK`.

Without a secret nothing is posted. A failed post is a warning and never fails the check. Each person in
`team.members` can have a `"slack": "<member ID>"` (in Slack: their profile, ⋮, *Copy member ID*), so the
message mentions them. Messages show names, never email addresses. `"notify": {"digest": false}` or
`{"changes": false}` in `.oomm/config.json` turns either message off.

From a terminal, with the variables set in your own environment: `oomm.sh notify test` checks the
webhook, `notify item <id>` posts one item, `notify digest` the daily list, and `--dry-run` prints the
message instead of posting it. Webhook addresses are secrets: never put them in a file in the repository.

### Related context

`bash .oomm/oomm.sh related <id>` lists what the knowledge base and past work already say about the code a
work item touches, so the assistant reads a few pages instead of browsing `docs/`:

- **Docs pages** (ADRs, known issues, improvements, architecture, ...) whose `sources:` cover the item's
  files, the same link `drift` uses.
- **Past work items** whose commits changed the same files, with whether they have a retro or plan to read.

The item's files are its branch's changes (when you're on its branch), otherwise the commits that changed
its `docs/work/<id>/` folder, plus existing paths named in back-ticks in its `plan.md` and
`implementation-plan.md`, plus any `--files <path>...`. Most shared files come first, five of each by
default (`--limit N`); `--json` for scripts. The intake, plan, implement and review skills and the
reviewer run it; it changes nothing. It matches files, not meaning: a page without `sources:` or a renamed
file isn't found. A merged branch counts as a whole, through its merge commit.

### Delivery metrics

`bash .oomm/oomm.sh metrics` reports the last 90 days (`--days N`, `--since YYYY-MM-DD`; `--json` for
other tools) from every work item's history, on every branch:

| Measure | What it is |
|---------|------------|
| Cycle time | time from a work item's creation to done, for each kind of work: median, average, longest |
| Waiting for approval | time from a stage's first "waiting on" (or from entering it) to its approval, per stage; and what waits now |
| Time in each stage | how long work stays in each stage |
| Rework | items reopened (and the reopen rate), kinds of work changed, hotfixes expedited |

Times come from `log.md`, where each row is stamped in UTC to the minute, and are shown in minutes, hours or
days (`--json` gives hours). Rows written before 1.2.7 have only a date and count from midnight UTC. Use the
numbers to see where work waits, not to compare people.

### Approvals audit

`bash .oomm/oomm.sh audit` lists every approval, expedite, confirmation, reopening and change of kind of
work. For each one it shows the date, the work item and stage, who approved, where they said it if someone
else recorded it, their exact words, and who recorded it. Options:
- `--since` and `--until` limit the dates;
- item ids limit it to those items;
- `--csv` writes it for a spreadsheet, and `--json` for other tools.

For example, `oomm.sh audit --since 2026-01-01 --csv > approvals.csv` gives an auditor the year's
approvals. It reads `log.md`, which only `oomm.sh` writes. Who committed each record is in git history.
With `approvals_via_pr` or signed approvals, the pull request check has also proven who gave each new
approval.

## What's inside

| Layer | Files | Role |
|-------|-------|------|
| Instructions | `AGENTS.md` | Read by every AI tool on every request, so kept short: reserved commands, how to work in any tool, the process, team and knowledge-base rules. `CLAUDE.md`, `GEMINI.md` and `.github/copilot-instructions.md` point to it. |
| Process reference | `.oomm/PROCESS.md` | Read when a step needs it: models, quick start per role, more commands, approval details, expedite, after merge, tracker, where the rules are enforced. Replaced on upgrade. |
| Configuration | `.oomm/config.json`, `presets/` | The whole process in one file: project, stages and gates per tier, team roster (several roles per person allowed), approvers, phase owners, document types and folders, commands, release, integrations, AI tools. Written by `oomm-init`; `oomm.sh process` prints it on one page. |
| Engine | `.oomm/oomm.sh`, `lib.sh`, `tools.sh`, `tracker.sh`, `init.sh`, `reports.sh`, `notify.sh`, `related.sh` | Every state change (`new`, `advance [--to]`, `approve --quote`, `reset`, `retier`, `wait`, `take`, `expedite`, `confirm-expedite`) plus `find`, `status [--due] [--html]`, `metrics`, `audit`, `notify`, `items`, `detect`, `kb new`, `index`, `drift`, `stale`, `validate`, `process`; for any tool `route`, `check`, `pack`; setup `init`, `setup`, `doctor`, `tools`, `upgrade`, `migrate`. Deterministic, so the rules apply the same way every time. |
| Skills | `.agents/skills/oomm-*` (21) | `oomm-init`, `oomm-status`, `oomm-sync`, `oomm-knowledge`, `oomm-intake`, and one per stage. Agent Skills standard; copied to `.claude/skills/` for Claude Code. |
| Subagents | `.oomm/agents/` | `reviewer`, `security-reviewer`, `qa`, run in fresh context for independent verification; `author` (drafts specs and plans), `investigator` (root causes) and `runner` (test and build runs). Generated into each tool's format. |
| Models | `models` in `.oomm/config.json` | Deep work (specs, plans, hard debugging, reviews) on the strongest model, code on a standard one, mechanical runs on a light one, through subagents and skills in each tool's format. `oomm.sh models` shows it; `.oomm/TOOLS.md` lists what each tool supports. |
| Hooks | `.oomm/hooks/` (`run.sh` adapts every tool's format), wired in `.claude/settings.json`, `.github/hooks/`, `.codex/`, `.gemini/`, `.cursor/`, `.agents/hooks.json`, `.kiro/` | Route reserved commands, recognise the work item and kind of request, and show state on every prompt; auto-detect settings on first use; block code changes (edits and shell writes) until approvals are recorded, freeze code after release approval; stop the assistant finishing with inconsistent records or an unwritten handoff. |
| Git hook | `.oomm/githooks/pre-commit` | The same rules for every commit, from any tool or person (`oomm.sh setup` installs it per clone). |
| CI | `.github/workflows/oomm.yml`, `.oomm/ci/` (GitLab, Azure DevOps, Bitbucket in `examples/`) | PR status comment and process check, including generated tool files being current; `/oomm approve` comments; daily overdue issue (GitHub). |
| Evals | `.oomm/evals/` | Routing evals: real phrasings → expected intent and work item. |
| Knowledge base | `docs/` | Living docs (map in `docs/README.md`), registers, standards, work items. |

Edit the sources (`AGENTS.md`, `.agents/skills/`, `.oomm/agents/`) and run `bash .oomm/oomm.sh tools sync`;
`.oomm/generated.txt` lists the generated files, and the pull request check fails if one is stale.

Oomm's own test suites are in `tests/` beside this guide (they aren't installed into projects):
`bash tests/run-all.sh` runs them all (`OOMM_TEST_BASH=/bin/bash` on macOS tests the oldest bash, 3.2),
starting with shellcheck over every script when it is installed (`OOMM_REQUIRE_SHELLCHECK=1` makes a missing
shellcheck a failure, for CI).

## Limitations
- **Model routing goes through subagents.** No AI tool lets a project switch the main conversation's
  model automatically, so deep and light work is handed to subagents on those models, and each person
  picks their session model (a standard one is best). Tools without subagent models (Copilot, Cursor,
  Kiro) use their own automatic model picker. Model names pinned in `config.json` age; the defaults use
  aliases that follow new versions where the tool has them.
- **Approvals given outside the conversation are reported, not proven.** The roster check makes sure the
  named person may approve, and git history shows who recorded it; for a hard guarantee, turn on
  CODEOWNERS so changes to `docs/work/` need the owner's PR review.
- **Identity comes from `git config user.email`**, which anyone can set. It's for routing and roles
  within a trusted team, not for security. Where approvals must be proven, use `approvals_via_pr`
  (pull request comments) or `require_signed_approvals` (signed commits).
- **Tool hooks are guard rails, and they differ.** Claude Code, Codex, Gemini CLI, Antigravity, Devin and
  Kiro get context on every prompt; Copilot and Cursor can't, so `AGENTS.md` makes them run `oomm.sh route`
  first. Some tools (JetBrains Junie and AI Assistant, Zed, Visual Studio and Xcode Copilot, chat
  assistants) have no hooks Oomm can use; for them the git hook and the pull request check are the
  enforcement. Hook formats change between tool releases; `oomm.sh doctor` and `.oomm/TOOLS.md` say what
  each needs.
- **The shell guard catches common forms, not all.** Redirection, `sed -i`, `tee`, `cp`, `mv`, `rm`,
  `touch`, `patch` and `git apply/checkout/restore` are checked; a script that writes files itself
  isn't. The instructions forbid working around the hooks, and the git hook checks what is committed.
- **`git commit --no-verify` skips the git hook.** The pull request check doesn't; make it required.
- **Approvals recorded in a clone are as trustworthy as git authorship.** The hooks refuse hand edits
  to approval lines, and the pull request check accepts a new approval only if the person named may
  approve that stage according to the default branch's roster. It can't prove that person said it:
  someone could commit a record by hand naming a real approver. What the check does without proof: an
  approval naming someone other than the person who committed it must say where it was given (`--via`,
  which `approve --by` requires); the pull request lists each such approval with who recorded it, and
  refuses one that says nothing. One recorded "via pull request N" must have that person's `/oomm` comment
  on the pull request. Where proof matters, turn on
  `process.approvals_via_pr` (`oomm-init`, GitHub only): a new approval then passes the check only if
  the person it names commented `/oomm approve <phase>` on that pull request, whoever committed it.
  A comment counts only if nobody but its author edited it: repository owners and maintainers can edit
  anyone's comment, so an edited one may not be its author's words. To fix a typo in your own
  `/oomm` comment, edit it yourself or post a new one. CODEOWNERS on `docs/work/` adds a reviewer either way.
- **Pull requests from dependency bots skip the check.** Only the bots listed in `process.ci_skip_bots`
  (default `dependabot[bot]` and `renovate[bot]`) are skipped; AI coding agents that open pull requests as
  bots are checked like anyone else. Add a release bot there if it opens pull requests.
- **The tracker link is one-way after import.** Oomm writes to the ticket; changes made in the tracker later (a
  new description, a status moved by hand) don't flow back, apart from `tracker link` re-reading the ticket.
  GitHub Projects (v2) board columns aren't moved: on GitHub a status is open, closed or a label.
- **Recognising the work item is a word match.** The hook says "may be about"; the assistant confirms
  when it isn't sure. Ids and ticket keys always match exactly.
- **The tier is the assistant's call.** It must state the tier and reason; the user can override it. A
  light tier (trivial, spike) chosen at the start needs no approval; the pull request shows each item's
  tier, and a large trivial change gets a warning. Changing to a lighter tier later needs an approver.
- **Without `approvals_via_pr`, an approval names a person but doesn't prove it was them.** `--by` is
  checked against the roster, and an approval for someone else needs `--via` and is listed on the pull
  request with who recorded it, but git authorship can be set to anything. Only pull request comments tie
  an approval to the approver's own GitHub account.
- **Teammates' work is visible once pushed.** Unpushed branches can't be seen by anyone else.
- **Metrics count clock time.** Nights and weekends count, and rows written before 1.2.7 have only a date,
  so their times are to the day. An item's history is read from its newest copy on any
  branch; rows only on an unpushed branch aren't counted.
- **Slack and Teams messages are sent from GitHub.** The daily message and the message on each push come
  from the workflow; on GitLab, Azure DevOps or Bitbucket, run `oomm.sh notify digest` on a schedule in
  your CI. A branch with no pull request gets no message on push, but is in the daily one once pushed.
- **Evidence from outside systems** (deployments, monitoring, analytics) needs access or the user's help;
  the assistant never invents numbers.
- **Chat assistants without the repository** (ChatGPT, Gemini, Claude.ai) get a brief from `oomm.sh pack`;
  what they write is saved and moved on in the repository, where the rules apply.
