# Changelog

What changed in each release of Oomm, newest first. To upgrade a project, run `bash .oomm/oomm.sh upgrade`,
review the diff and commit it. A release that needs you to do something says so under **Upgrade notes**.

## v1.1.0 (2026-12-04)

- **The whole process on one page:** `oomm.sh process` prints each kind of work's stages, who usually does
  and who approves each stage (by role and name), the team and their roles, where each kind of document
  goes, branches, environments and the tracker.
- **Your own document types:** the knowledge base's types and folders (ADR, known issue, improvement,
  flow, feature, API, runbook) are now `knowledge.types` in `.oomm/config.json`. Add a type (an RFC, a
  postmortem…) or move one to another folder; `kb new` and `index` follow it, and `validate` checks it.
- **Four eyes:** with `process.require_distinct_approver`, nobody who changed a stage's document may approve
  it, in `approve` and in the pull request check. On in the Strict preset, with `approvals_via_pr`.
- **A warning for large trivial changes** on the pull request (`process.trivial_max_lines`, default 50).
- **Your own additions to skills** in `.oomm/custom/<skill>.md`, which upgrades never touch.
- **Upgrades refuse to downgrade** a project whose settings come from a newer Oomm.
- A test proves a pull request can't switch off its own gates: the check uses the default branch's rules.
- **Several roles per person** is now tested and documented: a member with `"roles": ["qa", "developer"]`
  may approve as either role, and isn't handed off at a stage either role owns.

**Upgrade notes:** nothing to do. The upgrade adds `knowledge.types`, with the usual types, to your
`config.json`. The new `process` settings default to off (`require_distinct_approver`) or 50
(`trivial_max_lines`) when absent.

## v1.0.0 (2026-12-04)

The first release.

- One lifecycle for every AI coding tool (Claude Code, GitHub Copilot, Cursor, Codex, Gemini CLI,
  Antigravity, Devin/Windsurf, Kiro, and any tool that reads `AGENTS.md`), with tiers for initiatives,
  features, bugs, hotfixes, tech work, spikes, tests and trivial changes.
- Approval gates recorded with the approver's own words, from a terminal or a `/oomm approve` comment on a
  pull request. With `approvals_via_pr`, the approver must have commented on the pull request themselves.
- Enforcement in every tool's hooks, a git pre-commit hook and a pull request check. Dependabot and
  Renovate are the only bots skipped, and `process.ci_skip_bots` changes that list.
- `oomm-status`, a daily *work needing attention* issue, the knowledge base with drift and staleness checks,
  and Jira, GitHub Issues and Azure Boards integration. The tracker warns when its URL isn't https.
- Install with one command, check for updates with `oomm.sh doctor`, and upgrade with `oomm.sh upgrade`.
- *The PG Story* in `guide/`: how a team works with Oomm, in 14 chapters.
