---
title: Test strategy
owner: qa
last_reviewed: 2026-12-10
sources: tests/, template/.oomm/evals/, .github/workflows/test.yml, .github/workflows/release.yml, .github/workflows/oomm.yml, .shellcheckrc, CONTRIBUTING.md
status: draft
---

# Test strategy

Oomm is shell scripts, so every test drives the engine, hooks, installer and CI scripts through their
command line, in throwaway git repositories. `bash tests/run-all.sh` runs everything
(`tests/run-all.sh:1-23`); it is also `commands.test` in this repository's `.oomm/config.json`, and
`bash tests/shellcheck.sh` is `commands.lint`.

## Test levels
| Level | What it covers | Tools | Where | Runs in CI? |
|-------|----------------|-------|-------|-------------|
| Static analysis | Every `*.sh` in `install.sh`, `tests/` and `template/.oomm/`, plus `githooks/pre-commit`, at severity `warning` | shellcheck, settings in `.shellcheckrc` (bash dialect, follow sourced files, `SC1010` off) | `tests/shellcheck.sh` | Yes. Required on Ubuntu (`OOMM_REQUIRE_SHELLCHECK=1`, `test.yml:18-19`); on macOS it is skipped if shellcheck isn't installed (`tests/shellcheck.sh:9-14`) |
| Template consistency | The template's `config.json` validates; generated tool files match their sources; the eval runner's fixture tiers equal the default config | `oomm.sh validate`, `oomm.sh tools check`, `jq` | `tests/run-all.sh:7`, `tests/run-all.sh:16-21` | Yes |
| Unit | No separate unit level: functions in `lib.sh` and the other engine files are tested through the commands that use them. `tests/init.sh` checks the questions file on its own (`tests/init.sh:7-10`) | — | — | — |
| Integration (per area) | One suite per area, each against a fresh repository (table below) | bash, `t`/`finish` helpers (`tests/lib.sh:23-25`) | `tests/tools.sh`, `ci.sh`, `install.sh`, `init.sh`, `reports.sh`, `related.sh`, `tracker.sh` | Yes |
| End-to-end | Every tier's lifecycle, guards, team mode, work across branches and clones, knowledge base; the demo builder | bash | `tests/e2e.sh`, `tests/demo.sh` | Yes |
| Routing evals | The prompt hook's deterministic layer: reserved words, intent, recognised work item, for 165 real phrasings. Run twice: with the default config and with the initiative tier off and the feature tier trimmed | `run-routing-evals.sh` | `template/.oomm/evals/routing.tsv`, `tests/run-all.sh:9-15` | Yes |
| Performance | `oomm.sh related` with 200 past items and 100 pages under 2 s, fastest of 3 runs | bash `time` | `tests/related.sh:105-123` | Yes |
| Accessibility | Not tested. The dashboard (`template/.oomm/dashboard.html`) has `aria-label`s on its filters, but nothing checks them | — | — | No |

### What each suite covers
Check counts are the last recorded runs, not live numbers: `docs/work/2026-12-08-dogfooding-fixes/qa.md:29-37`,
`e2e` from `docs/work/2026-12-12-guard-runtime/` (implementation run), and `reports` from
`docs/work/2026-12-10-webhook-on-stdin/qa.md`. Each suite prints `<name>: PASS=n FAIL=n`
(`tests/lib.sh:25`).

| Suite | Covers | Checks (last recorded) |
|-------|--------|------------------------|
| `e2e.sh` | First use and detect; guards with no work item (edits and shell writes); reserved words and intent; feature lifecycle (phase and approvals only through `oomm.sh`, `--to`, reset); other tiers; detect for mobile, desktop and native stacks; `migrate`; dashboard; team mode, custom skill additions, several roles, four eyes; across branches and clones; option parsing and per-command help; due items and union merge; knowledge base and custom document types | 1011 (the Unicode case-folding checks are skipped, and counted, on case-sensitive file systems) |
| `tools.sh` | Pre-tool hook in every tool's input format; prompt and session context; stop hook; `route` and `pack`; the git pre-commit hook; `tools sync` keeping other settings; model routing | 119 |
| `ci.sh` | The pull request check (`oomm-pr-status.sh`) and `/oomm` comment commands against a bare remote: release gate and code freeze, `--by`/`--via`, signed approvals, edited comments, four eyes, Strict preset, retier, trivial size warning, skipped bots, done items without a release gate | 96 |
| `install.sh` | Merging into a repository with its own `AGENTS.md`, `CLAUDE.md`, settings and `.gitattributes`; chosen tools only; versions match (`VERSION`, `package.json`, changelog section); the npx entry point when `node` is present (`tests/install.sh:71-74`); upgrade, update notices and tampered-archive refusal against a fake GitHub over `file://` | 59 |
| `init.sh` | The terminal wizard (`oomm.sh init`), the questions file applying cleanly to every preset, and the installer's offer | 42 |
| `reports.sh` | `metrics`, `audit` and `notify` from work items with a known history | 45 |
| `related.sh` | `oomm.sh related`: matching pages and past items, skills naming it, speed | 38 |
| `tracker.sh` | Jira, GitHub Issues and Azure Boards against a fake `curl`; no tracker changes nothing | 89 |
| `demo.sh` | `demo/make-demo.sh` builds; each branch is at the promised stage; every approval passes the PR check | 13 |

## Environments and test data
- **No shared environments.** Each suite creates a temporary folder, copies `template/` into a new git
  repository, and deletes it on exit (`tests/lib.sh:18-20`, `tests/lib.sh:30-34`).
- **Isolated from the tester's machine.** Global and system git config are ignored, and variables an AI
  tool or CI sets (`CLAUDE_PROJECT_DIR`, `OOMM_ROOT`, `CI`…) are unset (`tests/lib.sh:10-13`). Git's
  background auto maintenance is off (`tests/lib.sh:14-16`): a repack it starts after a commit can race the
  next commits in a fixture and lose objects ("could not parse HEAD").
- **No network.** Update checks point at a `file://` path (`tests/lib.sh:21`); the tracker suite uses a fake
  `curl` (`tests/tracker.sh:11`); the installer suite uses a fake GitHub over `file://`
  (`tests/install.sh:64`); CONTRIBUTING.md says the tests never need network access.
- **Synthetic data only**: people such as "Dev One <dev@x.io>" (`tests/lib.sh:33`), fixture work items and
  pages made by the suites.
- **Which bash.** `OOMM_TEST_BASH` sets the bash the engine runs under (`tests/lib.sh:9`); `/bin/bash` on
  macOS is 3.2, the oldest supported.

## CI
| Workflow | When | What it runs |
|----------|------|--------------|
| `.github/workflows/test.yml` | Push to `main`, every pull request | `tests/run-all.sh` on `ubuntu-latest` (bash 5, GNU tools, shellcheck required) and `macos-latest` with `OOMM_TEST_BASH=/bin/bash` (bash 3.2, BSD tools); `fail-fast: false` (`test.yml:13-29`) |
| `.github/workflows/release.yml` | Push of a `v*` tag | Checks the tag matches `VERSION`, `package.json` and a changelog section, then runs `tests/run-all.sh` with shellcheck required, on Ubuntu only, before building and publishing (`release.yml:19-29`) |
| `.github/workflows/oomm.yml` | Pull requests, `/oomm` comments, weekday schedule | This repository's own installed process check (`pr-status` job, `oomm.yml:48`): process records, approvals, code freeze, generated files. It doesn't run the test suites |

`main` accepts only pull requests that pass the `test` workflow and have the maintainer's approval
(CONTRIBUTING.md).

## Regression suite
The whole of `tests/run-all.sh` is the regression suite: it must pass on both CI platforms for every pull
request and again before every release. The critical journeys it protects:
- a work item moving through each tier, with approvals recorded only through `oomm.sh` (`e2e.sh`);
- code blocked without approvals and frozen after release, in every tool's hook format and in the git hook
  (`e2e.sh`, `tools.sh`);
- the pull request check accepting only roster-backed approvals and refusing code changed after release
  approval (`ci.sh`);
- install and upgrade keeping a project's own files, and refusing an archive that fails its checksum
  (`install.sh`);
- plain-language requests routed to the right intent and work item (routing evals).

## Defects
- **Found and not fixed now:** a known issue (`oomm.sh kb new known-issue "<title>"`, folder
  `docs/known-issues/`). In this repository, fixed entries are removed once released
  (`docs/known-issues/README.md`).
- **Fixed:** a `bug` work item; the fix comes with a test that reproduced it
  ([standards](../engineering/standards.md) §2).
- **Misrouted phrasing:** add a row to `template/.oomm/evals/routing.tsv` before changing a pattern in
  `hooks/prompt-context.sh` (CONTRIBUTING.md).
- **Security problems:** reported privately through GitHub's *Report a vulnerability* (SECURITY.md).
- Triage and priority rules: Unknown — ask tech-lead.

## Gaps
- **No coverage measurement.** There is no coverage tool for the shell code; `commands.coverage` is empty
  while `coverage_min` is 80 in `.oomm/config.json`.
- **Bash 3.2 coverage is partial (to confirm).** Only the engine calls the suites make through
  `$B` use `OOMM_TEST_BASH`. `run-all.sh` runs the suites and the routing evals with `bash` from `PATH`
  (`tests/run-all.sh:8-14`), and the engine re-runs itself with `bash` from `PATH` in places
  (for example `template/.oomm/oomm.sh:123`). Whether `bash` on the macOS runner's `PATH` is 3.2 isn't
  checked.
- **The release run is Ubuntu only** (`release.yml:16`); bash 3.2 is covered by the `test` workflow on
  the merged commit.
- **Windows** (Git Bash, WSL) is supported (`README.md`) but not in the CI matrix; only a PowerShell
  syntax check exists (`tests/tools.sh:142-143`).
- **The AI tools themselves aren't run**; hook formats follow vendor documentation (`TOOLS.md:24-30`).
- **The GitLab, Azure DevOps and Bitbucket examples** in `template/.oomm/ci/examples/` have no tests.
- **This repository's installed copy** (root `.oomm/`, `.agents/`, `.claude/`) isn't tested; the suites
  use `template/` (`tests/lib.sh:30-34`).
- **Routing evals check only the hook's hints**, not which skill the model then loads
  (`run-routing-evals.sh:3-5`).
- **No accessibility check** of the dashboard.
