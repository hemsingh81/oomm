# Oomm

**One engineering process and one shared memory for a team, whichever AI coding assistant each person uses.**

Oomm is a set of files you add to a git repository. It makes Claude Code, GitHub Copilot, Cursor, OpenAI
Codex, Gemini, Antigravity, Devin/Windsurf, Kiro and other assistants follow the same lifecycle, from
business idea to production and back. Approvals are recorded with the approver's own words, and decisions and
documentation are kept in the repository instead of in each person's chat history.

```
 DISCOVER       DEFINE             DESIGN                         BUILD       VERIFY                SHIP               OPERATE   LEARN
 discovery ⛔ → requirement →      plan ⛔ → breakdown ⛔ →        implement → review → security →   release ⛔ → deploy → monitor → outcome → retro
 spike          spec ⛔                     impl-plan ⛔                       qa
                                                                     ⛔ = waits for approval · every stage can be switched on or off
```

## Why

On a team that uses AI assistants, context is easily lost. Decisions are made in a chat nobody else sees, and
half-done work sits on someone's branch. The docs drift from the code, and each assistant works in its own way.
Oomm moves that context into the repository:

- **Nobody has to learn the process.** People speak plainly ("let's test the invoice export", "approve the
  spec for ABC-12", "prod is down"). The assistant finds the work item, on whatever branch it is, sees what
  stage it's at, and takes the right next step.
- **The rules are enforced, not just suggested.** Tool hooks block code changes until the required approvals
  are recorded. A git pre-commit hook and a pull request check apply the same rules to every commit, whichever
  tool or person made it.
- **The team can see everything.** `oomm-status` shows every work item on every branch: its stage, owner,
  who it's waiting on, and what's overdue. People without a terminal get the same board as a web page, and
  Slack or Teams says each morning, and on each push, what waits on whom.
- **Managers and auditors get the numbers.** `oomm.sh metrics` shows cycle time, how long approvals take,
  where work waits and how often it's reopened. `oomm.sh audit` exports every approval, with who gave it,
  when and their exact words, for compliance.
- **The docs keep up with the code.** Each knowledge-base page lists the code it describes. Drift is detected,
  and docs change in the same pull request as the code.
- **It connects to your tracker.** Work items can be created from Jira, GitHub Issues or Azure Boards tickets,
  and the ticket gets a comment (and, optionally, a new status) as the work moves.

**Will it suit your project?** [USE-CASES.md](USE-CASES.md) covers web apps, ecommerce, banking and other
regulated work, mobile, desktop, games and embedded: how well each one fits and which preset to use.

**See it working first:** [`demo/`](demo/) builds a small to-do API whose team uses Oomm, with work waiting
for review, in QA and waiting for a go / no-go, and its team dashboard.

## Quick start

Requirements: `git`, `bash` 3.2 or later, and `jq`. On Windows, use Git Bash or WSL.

From the top-level folder of your repository:

```bash
curl -fsSL https://raw.githubusercontent.com/hemsingh81/oomm/main/install.sh | bash -s -- .                        # every supported AI tool
curl -fsSL https://raw.githubusercontent.com/hemsingh81/oomm/main/install.sh | bash -s -- . --tools claude         # only Claude Code
```

Or, with Node.js: `npx oomm-ai-kit` (add `--tools claude` to pick tools; `npx oomm-ai-kit@<version>` pins one).

This downloads the latest [release](https://github.com/hemsingh81/oomm/releases) and installs it only if it
matches the release's published SHA-256 checksum. To pin a release, put `OOMM_VERSION=vX.Y.Z` before `bash`.
If you'd rather read and verify everything before running it, see
[Installing with verification](SETUP.md#installing-with-verification).

The installer never overwrites your files. An existing `AGENTS.md`, `CLAUDE.md` or tool settings file is
merged, and anything else that already exists is left alone. Commit what it adds in one commit; each teammate
then runs `bash .oomm/oomm.sh setup` once in their own clone.

Installed at a terminal, the installer offers to set up the process there and then: a few questions, each
with a recommended answer (`bash .oomm/oomm.sh init` runs it later). Or open the repository in your AI tool
and type **`oomm-init`**, the same wizard with a one-question fast path, or just start asking for work: Oomm
detects your build, test and lint commands on first use.

### One feature, start to finish

1. **Ask:** "Let's add CSV export to invoices." The assistant finds no existing work, creates work item
   `ABC-12` (a feature) on branch `feature/ABC-12`, and writes `requirement.md`.
2. **Spec ⛔:** it drafts `spec.md` with acceptance criteria. The product owner approves in their own words,
   in the AI tool or by commenting `/oomm approve spec` on the pull request.
3. **Plan ⛔ and implementation plan ⛔:** the design and the task list, each approved by someone allowed to.
   Until then, the hooks block code changes.
4. **Implement:** tests first, then code, with the docs the plan named updated in the same change.
5. **Review, security, QA:** independent subagents that didn't write the code check it, then QA checks every
   acceptance criterion with evidence.
6. **Release ⛔:** the Definition of Done is checked; an approver approves the release, and the code is frozen.
7. **Merge:** the pull request check confirms the approvals against the default branch's roster, and fails
   until the release is approved or if code changed after that.
8. **Deploy, monitor, retro:** recorded in the same work item, so the next person sees the whole story.

At any point, someone else can say "pick up ABC-12" and carry on from the handoff note. The full story,
with a team, is in [guide/](guide/).

**Updates.** `bash .oomm/oomm.sh doctor` and the daily *work needing attention* issue say when a newer
release exists. To upgrade, run `bash .oomm/oomm.sh upgrade` (or `upgrade vX.Y.Z` for a given release). It
shows what changed, replaces the engine, skills and templates, and keeps your configuration, docs and
instructions. Review the diff and commit it; teammates get it with their next pull. What changed in each
release, and anything you need to do: [CHANGELOG.md](CHANGELOG.md).

## Daily use

| Type | For |
|------|-----|
| `oomm-init` | Set up or change the process: stages, approval gates, team and roles, commands, tracker |
| `oomm-status` | The team board: every work item on every branch, what needs you, what's overdue |
| `oomm-sync` | Bring the docs back in line with the code; `oomm-sync bootstrap` documents an existing system |

The whole process (stages, approval gates, the team and their roles, where each kind of document goes,
branches and environments) is one file, `.oomm/config.json`. `bash .oomm/oomm.sh process` prints it on one
page.

Everything else is plain language. [SETUP.md](SETUP.md) is the full guide: the kinds of work and their stages,
how requests are routed, how the team stays in sync, the tracker integration, and the known limitations.
Reports for anyone, from a terminal or by asking the assistant: `oomm.sh status --html <file>` (the team
dashboard), `oomm.sh metrics` (delivery metrics), `oomm.sh audit` (who approved what) and `oomm.sh notify`
(Slack and Teams messages); see [SETUP.md](SETUP.md#daily-use).
[template/.oomm/TOOLS.md](template/.oomm/TOOLS.md) lists what works in each AI tool and the one-time step each
one needs.

## What's in this repository

| Path | What it is |
|------|------------|
| [`install.sh`](install.sh) | Installs or upgrades Oomm in a repository (also copied into each project as `.oomm/install.sh`) |
| [`CHANGELOG.md`](CHANGELOG.md) | What changed in each release |
| [`template/`](template/) | What gets installed: `AGENTS.md`, the engine in `.oomm/` (`oomm.sh`, hooks, CI scripts, presets), the skills in `.agents/skills/`, the subagents, and the `docs/` knowledge-base skeleton |
| [`tests/`](tests/) | The test suites. They aren't installed into projects |
| [`SETUP.md`](SETUP.md) | The user guide |
| [`USE-CASES.md`](USE-CASES.md) | Which projects Oomm fits: web, ecommerce, banking, mobile, desktop, games and more |
| [`demo/`](demo/) | Builds a demo project whose team uses Oomm, with work at different stages |
| [`guide/`](guide/) | *The PG Story*: how a team works with Oomm, told as a story in 14 chapters, with one page per role and a flow cheat sheet |

## Contributing

Issues and pull requests are welcome. [CONTRIBUTING.md](CONTRIBUTING.md) explains how to run the tests and
how releases are made. To report a security problem privately, see [SECURITY.md](SECURITY.md).

## Licence

[MIT](LICENSE) © 2026 The Oomm authors
