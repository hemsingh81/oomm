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
  who it's waiting on, and what's overdue.
- **The docs keep up with the code.** Each knowledge-base page lists the code it describes. Drift is detected,
  and docs change in the same pull request as the code.
- **It connects to your tracker.** Work items can be created from Jira, GitHub Issues or Azure Boards tickets,
  and the ticket gets a comment (and, optionally, a new status) as the work moves.

## Quick start

Requirements: `git`, `bash` 3.2 or later, and `jq`. On Windows, use Git Bash or WSL.

```bash
./install.sh /path/to/your-repo                          # every supported AI tool
./install.sh /path/to/your-repo --tools claude,copilot   # only the tools your team uses
```

The installer never overwrites your files. An existing `AGENTS.md`, `CLAUDE.md` or tool settings file is
merged, and anything else that already exists is left alone. Commit what it adds in one commit; each teammate
then runs `bash .oomm/oomm.sh setup` once in their own clone.

Then open the repository in your AI tool. Either type **`oomm-init`** (a setup wizard with a one-question fast
path) or just start asking for work: Oomm detects your build, test and lint commands on first use.

To upgrade later: `./install.sh /path/to/your-repo --upgrade`. This replaces the engine, skills and templates
and keeps your configuration, docs and instructions.

## Daily use

| Type | For |
|------|-----|
| `oomm-init` | Set up or change the process: stages, approval gates, team and roles, commands, tracker |
| `oomm-status` | The team board: every work item on every branch, what needs you, what's overdue |
| `oomm-sync` | Bring the docs back in line with the code; `oomm-sync bootstrap` documents an existing system |

Everything else is plain language. [SETUP.md](SETUP.md) is the full guide: the kinds of work and their stages,
how requests are routed, how the team stays in sync, the tracker integration, and the known limitations.
[template/.oomm/TOOLS.md](template/.oomm/TOOLS.md) lists what works in each AI tool and the one-time step each
one needs.

## What's in this repository

| Path | What it is |
|------|------------|
| [`install.sh`](install.sh) | Installs or upgrades Oomm in a repository |
| [`template/`](template/) | What gets installed: `AGENTS.md`, the engine in `.oomm/` (`oomm.sh`, hooks, CI scripts, presets), the skills in `.agents/skills/`, the subagents, and the `docs/` knowledge-base skeleton |
| [`tests/`](tests/) | The test suites. They aren't installed into projects |
| [`SETUP.md`](SETUP.md) | The user guide |
| [`guide/`](guide/) | *The DabbaDost Story*: how a team works with Oomm, told as a story in 14 chapters, with one page per role and a flow cheat sheet |

## Contributing

```bash
bash tests/run-all.sh                            # every suite
OOMM_TEST_BASH=/bin/bash bash tests/run-all.sh   # the same, on macOS's bash 3.2 (the oldest supported)
```

`run-all.sh` runs shellcheck over every script (when it's installed; set `OOMM_REQUIRE_SHELLCHECK=1` to make
a missing shellcheck fail), then the end-to-end, tools, CI, install and tracker suites, and finally the
routing evals.

- **Edit only the sources:** `template/AGENTS.md`, `template/.agents/skills/` and `template/.oomm/agents/`.
  Then run `bash .oomm/oomm.sh tools sync` from `template/` to regenerate each tool's copies.
  `template/.oomm/generated.txt` lists the generated files, and the check fails if any is stale.
- **Keep it portable:** bash 3.2 (no associative arrays, no `mapfile`, no `${var,,}`), and BSD and GNU
  `sed`, `date` and `grep`.
- **Routing:** when a phrasing is misrouted, add a row to
  [`template/.oomm/evals/routing.tsv`](template/.oomm/evals/routing.tsv) before changing a pattern in
  `hooks/prompt-context.sh`.
- **Never needs network access:** the tests run against throwaway git repositories, and the tracker suite
  uses a fake `curl`.

## Licence

[MIT](LICENSE) © 2026 The Oomm authors
