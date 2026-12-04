# Changelog

What changed in each release of Oomm, newest first. To upgrade a project, run `bash .oomm/oomm.sh upgrade`,
review the diff and commit it. A release that needs you to do something says so under **Upgrade notes**.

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
- *The DabbaDost Story* in `guide/`: how a team works with Oomm, in 14 chapters.
