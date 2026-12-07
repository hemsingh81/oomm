# Chapter 2 · Setting the Table

*Flow: installing Oomm and setting up the process · Roles: tech lead (sets up), every team member (one-time
setup) · Reserved command: `oomm-init`*

---

### Tuesday 5 January 2027, 9:05 am · Vikram's desk

Vikram clones Oomm next to the company repository and runs one command.

```bash
./install.sh ~/code/pg --tools claude
```

The installer copies in the engine (`.oomm/`), the skills (`.agents/skills/`), the knowledge-base skeleton
(`docs/`) and Claude Code's files (`.claude/`: settings with the hooks, skills and subagents). PG already has an `AGENTS.md` with build notes and a
`CLAUDE.md`. Oomm merges its section into both, between markers, and leaves the team's own text where it
was. Nothing is overwritten.

> At a terminal, the installer also offers to set up the process there and then (`oomm.sh init`), asking
> the same questions as `oomm-init` without an AI tool. Vikram says no: he wants Claude to draft the
> project description from the README.

He opens the repository in VS Code, starts Claude Code in its panel, and types the one word he needs.

**Vikram:** `oomm-init`

The assistant reads the repository first. It finds a Node.js backend, a React web app, a React Native app,
`npm test`, ESLint, a coverage script, GitHub Actions and 214 commits from seven contributors. Then it offers
a choice:

> **Assistant:** I've detected your commands and stack. You can take the **recommended setup** (the
> Standard process: every kind of work and its usual approval gates) and only tell me your team, or go
> through each section. Recommended: the fast path; you can change any part later with `oomm-init stages`,
> `oomm-init team` and so on.

**Vikram:** "Fast path. We're a team, not solo."

### 9:20 am · The roster

The assistant asks for the team: names, emails, roles, and GitHub handles so that people can approve on
pull requests. Vikram reads it out from the HR sheet.

```json
"team": {
  "mode": "team",
  "roles": ["product-owner", "business-analyst", "tech-lead", "developer", "qa", "devops"],
  "members": [
    { "name": "Kavita Sharma",   "email": "kavita@pg.example",  "github": "kavita-pg",  "roles": ["product-owner"] },
    { "name": "Neha Agarwal",    "email": "neha@pg.example",    "github": "neha-pg",    "roles": ["business-analyst"] },
    { "name": "Vikram Malhotra", "email": "vikram@pg.example",  "github": "vikram-pg",  "roles": ["tech-lead"] },
    { "name": "Rohit Verma",     "email": "rohit@pg.example",   "github": "rohit-pg",   "roles": ["developer"] },
    { "name": "Ananya Mishra",   "email": "ananya@pg.example",  "github": "ananya-pg",  "roles": ["developer"] },
    { "name": "Pooja Saxena",    "email": "pooja@pg.example",   "github": "pooja-pg",   "roles": ["qa", "developer"] },
    { "name": "Arjun Chauhan",   "email": "arjun@pg.example",   "github": "arjun-pg",   "roles": ["devops"] }
  ]
}
```

**Assistant:** "Pooja has two roles?"

**Vikram:** "She writes the automated tests herself, so she's QA and a developer. Anyone can hold several
roles: they may do and approve whatever any of their roles allows."

Then it shows who approves what and who usually does each stage, the Standard defaults:

| Gate ⛔ | Who may approve |
|--------|-----------------|
| discovery | product-owner (Kavita) |
| spec | product-owner, business-analyst (Kavita, Neha) |
| plan | tech-lead (Vikram) |
| breakdown | product-owner, tech-lead (Kavita, Vikram) |
| impl-plan | tech-lead, developer (Vikram, Rohit, Ananya, Pooja) |
| release | tech-lead, product-owner (Vikram, Kavita) |

| Stage | Usually done by |
|-------|-----------------|
| discovery, breakdown, delivery, outcome | product-owner |
| requirement, spec | business-analyst |
| plan, release, retro | tech-lead |
| impl-plan, implement, spike, review, security | developer |
| qa | qa |
| deploy, monitor | devops |

**Vikram** (thinking aloud): "Developers can approve implementation plans. Fine by the tool. But as a team,
I'd like to see each one for the first few months." He makes a note to say so at standup. It's a team
agreement, not a setting, and the agreement goes into `docs/process-changes.md` along with everything else.

### 9:40 am · Jira and GitHub

The assistant asks about integrations.

**Vikram:** "Jira, project PG. Move the ticket to *In Progress* when coding starts, *In QA* at QA, *Done*
when it's finished."

```json
"tracker": {
  "type": "jira",
  "url": "https://<our Jira site>",
  "project_key": "PG",
  "comments": true,
  "statuses": { "implement": "In Progress", "qa": "In QA", "done": "Done" },
  "types": {}
}
```

**Assistant:** "Each person needs `JIRA_EMAIL` and `JIRA_API_TOKEN` in their own environment. I never write
tokens into a file. For approvals made by commenting on GitHub pull requests, add the same two as repository
secrets. `oomm.sh tracker check` tests the connection."

It also offers the GitHub workflow (`.github/workflows/oomm.yml`). This gives every pull request a status
comment and a check that fails if code changed without the approvals the process needs. It also lets
approvers comment `/oomm approve spec` on a pull request without ever opening an AI tool. Every weekday
morning, it opens an issue listing anything overdue.

**Vikram:** "That last part is for Kavita. She lives in GitHub notifications and chat, not terminals."

The assistant writes `.oomm/config.json`, the project header in `AGENTS.md`, and a first row in
`docs/process-changes.md`, then validates everything. Vikram commits it all in one commit,
`chore: adopt Oomm`, and pushes.

Everything they just decided lives in that one file: the stages for each kind of work, the gates, the team
and their roles, who approves what, where each kind of document goes, the branches and the environments.
Vikram wants the team to see it without reading JSON, so he prints it and pins it in the team chat:

```bash
bash .oomm/oomm.sh process
```

```
Oomm process for PG
Preset: standard · team mode: team · Oomm v1.1.1 · settings: .oomm/config.json (change them with oomm-init)

Kinds of work and their stages (⛔ = waits for an approval)
  feature     requirement → spec⛔ → plan⛔ → impl-plan⛔ → implement → review → security → qa → release⛔ → deploy → monitor → retro
  …

Stages: what each writes, who usually does it, and who approves (⛔)
  spec         spec.md                 done by business-analyst (Neha Agarwal) · ⛔ approved by product-owner (Kavita Sharma), business-analyst (Neha Agarwal)
  impl-plan    implementation-plan.md  done by developer (Rohit Verma, Ananya Mishra, Pooja Saxena) · ⛔ approved by tech-lead (Vikram Malhotra), developer (Rohit Verma, Ananya Mishra, Pooja Saxena)
  qa           qa.md                   done by qa (Pooja Saxena)
  release      release.md              done by tech-lead (Vikram Malhotra) · ⛔ approved by tech-lead (Vikram Malhotra), product-owner (Kavita Sharma)
  …

Team
  …
  Pooja Saxena <pooja@pg.example> @pooja-pg: qa, developer
  …

Where things are written
  adr          docs/adr/YYYY-MM-DD-<slug>.md            a significant decision: context, options, decision, consequences
  runbook      docs/runbooks/<slug>.md                  how to handle an alert or an operation: exact commands
  …
```

**Neha:** "So if I ever wonder who approves a spec, or where runbooks go…"

**Vikram:** "Run that. It's generated from the settings, so it's never out of date."

---

### 11:00 am · Standup · "Everybody run one command"

**Vikram:** "From today, every piece of work goes through Oomm. You don't need to learn it: talk to your
assistant normally. There's one thing to do once in your clone."

```bash
git pull && bash .oomm/oomm.sh setup
```

Here is what happens on each machine:

- **Rohit** runs it in VS Code's terminal, then asks Claude Code "how does checkout work?" to test it. A line appears in his
  assistant's context before it answers:
  ```
  [oomm] At the keyboard: Rohit Verma <rohit@pg.example>; roles: developer.
  ```
  **Rohit:** "It knows who I am."
  **Vikram:** "It knows what git says you are. Fine for routing and roles inside a team. The real checks
  are on GitHub."
- **Ananya**, **Pooja** and **Arjun** run it too. Nobody has anything else to set up: the Claude Code
  extension in VS Code loads the hooks, skills and subagents from `.claude/` by itself. Arjun then runs
  `oomm.sh doctor`, the one part he enjoys. It reports that git, bash and
  jq are present, the git hook is installed, the tool files are current, and
  his Jira token is set.
- **Neha** runs it and opens `docs/README.md`, the map of the knowledge base: product overview,
  glossary, features, architecture, flows, data model, APIs, decisions (ADRs), known issues, improvements,
  runbooks. Most pages are empty skeletons. "This is my favourite kind of empty."
- **Kavita** doesn't run anything. Vikram shows her two things instead. On any pull request she can
  comment `/oomm approve spec` with her reasons on the next lines, and the bot records it in her words.
  And whatever she says in standup or chat counts too, as long as someone records it
  with her exact words. "Nobody will ever put words in your mouth. The tool refuses an approval without a
  quote."

**Kavita:** "And if someone types my name on an approval I never gave?"

**Vikram:** "The pull request check compares every new approval with the roster on `main`. Someone could
still type your name, so the approval line can be faked by a person with access. That's why, if it ever
matters, we switch on approvals-by-pull-request-comment only." He doesn't know it yet, but in Chapter 12
it will matter.

### 11:20 am · The three reserved words

Vikram writes them on the glass wall, the only three things anyone ever needs to type:

| Type | What it does |
|------|--------------|
| `oomm-init` | Set up or change the process (stages, gates, team, commands, tools, tracker) |
| `oomm-status` | The team board: every work item on every branch, who it's waiting on, what's overdue |
| `oomm-sync` | Bring the docs back in line with the code |

"Everything else," he says, "is plain Hindi-English, like you'd say it to a colleague. 'Let's test the
invoice', 'approve the spec', 'prod is down'. The assistant works out the rest."

**Siddharth** isn't there yet. He joins in two weeks, and the setup takes him four minutes.

### 2:00 pm · Documenting what already exists

Neha's map is mostly empty, but PG's code isn't. Vikram types the third reserved word with an
argument:

**Vikram:** `oomm-sync bootstrap`

The assistant reads the codebase and drafts the living pages for what's already there. Vikram reviews them
before they're committed:
- the product overview;
- the checkout and payment flows, each with a Mermaid diagram;
- the data model;
- the existing APIs;
- a glossary seeded with *thali*, *dabba*, *kitchen cut-off*.

Each page lists the code it describes in its front matter (`sources`) and the date it was last checked
(`last_reviewed`). From now on, Oomm can tell when the code moves and the page doesn't. By 6 pm there are 14
pages. Each one says *"Bootstrapped; verify before relying on it"* until someone who knows the area has
read it. Rohit reads the payments page and fixes two things.

---

## Behind the scenes

| Step | Who | Command or file |
|------|-----|-----------------|
| Install into the repository, keeping existing files | Vikram | `./install.sh <repo> --tools …` |
| Set up the process: preset, team, approvers, tracker, workflow | Vikram | `oomm-init` (fast path), which writes `.oomm/config.json` and `docs/process-changes.md` |
| One-time setup per clone (git hook, tool files, prerequisites) | Everyone with a clone | `bash .oomm/oomm.sh setup` |
| Document the existing system | Vikram | `oomm-sync bootstrap`: living pages with `sources` and `last_reviewed` |
| See the whole process on one page | Vikram (anyone) | `bash .oomm/oomm.sh process` |
| Check the machine | Arjun | `bash .oomm/oomm.sh doctor`, `bash .oomm/oomm.sh tracker check` |
| Approve without an AI tool | Kavita | `/oomm approve <phase>` on a pull request, or say it and have it recorded with `--by`, `--via` and `--quote` |

**Things worth knowing**
- **One file holds the whole process.** `.oomm/config.json` has the stages, gates, team, roles (several
  per person if needed), approvers, document types and their folders, branches and environments.
  `oomm.sh process` prints it; `oomm-init` changes it.
- **The roster is the source of truth for roles.** Approvals are checked against the roster on the default
  branch, so a pull request can't add an approver to approve itself.
- **Identity comes from `git config user.email`.** That's enough for routing work and showing who's at the
  keyboard. Hard guarantees come from the pull request check and, if you turn it on, approvals only by pull
  request comment (Chapter 12).
- **Tokens live in each person's environment**, never in the repository.
- **Process changes are logged** in `docs/process-changes.md`, so in six months someone can see when and why
  the team's way of working changed.

Next: [Chapter 3 · Is It Worth Cooking?](03-is-it-worth-cooking.md)
