---
title: Engineering standards
owner: tech-lead
last_reviewed: 2026-12-09
sources: CONTRIBUTING.md, SECURITY.md, .shellcheckrc, install.sh, tests/lib.sh, tests/run-all.sh, template/.oomm/oomm.sh, template/.oomm/lib.sh, template/.oomm/tools.sh, template/.oomm/tracker.sh, template/.oomm/generated.txt, .github/workflows/
status: draft
---

# Engineering standards

The baseline every change to Oomm is designed, built and reviewed against. Oomm is bash and `jq`: the
engine (`template/.oomm/*.sh`), hooks (`template/.oomm/hooks/`), CI scripts (`template/.oomm/ci/`), the git
hook (`template/.oomm/githooks/pre-commit`), the installer (`install.sh`) and the test suites (`tests/`).
Where the codebase already has an established pattern, the pattern wins; note the difference here.

Reviewers cite these sections by number (for example "§3 Security") in their findings.

## 1. Code design
- **Readable first.** Clear names that say what, not how. Small functions with one job. No clever tricks
  where plain code works. Comments explain why, not what; no commented-out code; no `TODO` without a
  work item or ticket.
- **One source of truth.** Each rule lives once: the phase order in `ALL_PHASES` (`template/.oomm/lib.sh:28`),
  defaults in `template/.oomm/config.json`, shared helpers in `lib.sh`. Work item state changes only
  through `oomm.sh` (`template/AGENTS.md:110-111`).
- **YAGNI.** Build what the spec asks for. Small, reviewable changes; one change per pull request
  (CONTRIBUTING.md).

Project-specific:
- **Bash 3.2 or later**, `#!/usr/bin/env bash`, not POSIX `sh` (`.shellcheckrc`). No associative arrays,
  no `mapfile`/`readarray`, no `${var,,}`/`${var^^}` (CONTRIBUTING.md; `lib.sh:3`). Lower-case with
  `lower()` (`lib.sh:57`); indexed arrays and `[[ ]]` are fine (`tests/shellcheck.sh:15-16`).
- **Portable across BSD and GNU** `sed`, `date` and `grep` (CONTRIBUTING.md). Patterns in use: try the BSD
  form then the GNU one (`date -v… || date -d…`, `oomm.sh:25`; `date -j -f … || date -d …`, `lib.sh:90`);
  in-place edits as `sed -i.bak … && rm` (`tests/lib.sh:27-28`); `sed -E` for extended regex.
- **JSON only through `jq`.** Read config with `cfg` (`lib.sh:103`); build JSON with `jq -n --arg`
  (`tracker.sh:257`), never by string concatenation. `jq` and `git` are checked at start
  (`oomm.sh:14-15`).
- **Script layout.** `oomm.sh` sources `lib.sh`, `tools.sh` and `tracker.sh` (`oomm.sh:11-19`); each command
  is a `cmd_<name>` function, dispatched by one `case` (`oomm.sh:1276-1319`). Larger, less used areas
  live in their own file, sourced only for their command (`reports.sh`, `related.sh`, `notify.sh`,
  `init.sh`: `oomm.sh:1303-1310`). Put a `# shellcheck source=<file>` line before each `.`.
- **Shell options.** Executable entry points use `set -uo pipefail` (`oomm.sh:7`, every hook, the CI
  scripts, `template/.oomm/githooks/pre-commit:5`, `install.sh:17`, `tests/lib.sh:4`); sourced libraries set none.
  `set -e` isn't used (only in `demo/make-demo.sh:11`): check each failure that matters and stop with
  `die` (`oomm.sh:13`).
- **Failure and exit codes.** `die` prints `oomm: <message>` to stderr and exits 1 (`oomm.sh:13`); a hook
  blocks with exit 2 and its message (`lib.sh:55`); `drift --strict` exits 3 (`oomm.sh:971`).
- **Messages people read.** Plain English that says what happened and what to do next, often with the
  command to run, for example `item_file` (`oomm.sh:33`) and the STOP line (`oomm.sh:164`). Existing text
  uses British spelling ("behaviour", "licence").

## 2. Testing
- **Test first.** Write the test, watch it fail for the right reason, then make it pass. Every acceptance
  criterion has a test that would fail if it broke; every bug fix has a test that reproduced the bug.
- **Deterministic.** No dependence on time, order, network or shared state. A timing check uses the
  fastest of several runs (`tests/related.sh:114-121`).
- **Readable.** One behaviour per check; the check's name states the behaviour.
- **Synthetic data only.**

Project-specific:
- **Every change comes with tests** in `tests/*.sh` (CONTRIBUTING.md; "Tests with code",
  `template/AGENTS.md:166-167`). A suite sources `tests/lib.sh`, builds throwaway repositories with
  `new_repo`, records checks with `t "<behaviour>" <want> <got>` and ends with `finish <suite>`
  (`tests/lib.sh:23-34`). A new suite is added to the loop in `tests/run-all.sh:8`.
- **Run the engine as `$B …`** so `OOMM_TEST_BASH` applies (`tests/lib.sh:9`), and use `sedi` for in-place
  edits (`tests/lib.sh:28`).
- **No network**: fake `curl` (`OOMM_CURL`, `tracker.sh:143`), `file://` release sources
  (`tests/lib.sh:21`).
- **Before a pull request:** `bash tests/run-all.sh`, and on macOS also
  `OOMM_TEST_BASH=/bin/bash bash tests/run-all.sh` (CONTRIBUTING.md). Paste the real `PASS=n FAIL=n`
  lines as evidence (`template/AGENTS.md:166-167`).
- **Routing:** when a phrasing is misrouted, add a row to `template/.oomm/evals/routing.tsv` before
  changing a pattern in `hooks/prompt-context.sh` (CONTRIBUTING.md).
- **Coverage:** no coverage tool is set up for the shell code; `commands.coverage` is empty although
  `coverage_min` is 80 in `.oomm/config.json`. Whether a threshold applies: Unknown — ask tech-lead.
- Levels, suites and gaps: [test strategy](../quality/test-strategy.md).

## 3. Security (secure by default)
- **Injection:** no string-built shell commands or JSON; quote every expansion; never `eval` input.
- **Secrets:** never in code, files in the repository, logs, URLs or error messages.
- **Dependencies:** maintained and pinned; adding one needs a reason in the plan.
- **Least privilege** for tokens and CI.
- **Threat model** in the plan for any change that adds an entry point or touches approvals.

Project-specific:
- **What is at stake** (SECURITY.md): hooks, the git hook and workflows that comment on pull requests and
  record approvals. A flaw could skip an approval, forge one, or run code. Treat changes to
  `hooks/`, `githooks/`, `ci/`, `cmd_approve` and the workflows as security-relevant.
- **Credentials only from the environment.** Tracker tokens come from each person's environment and reach
  `curl` on standard input (`-K -`, `tracker.sh:143-149`), so they don't appear in the process list;
  webhook addresses are repository secrets or environment variables, never files (`SETUP.md:387-399`).
- **Sanitise what is written into records**: `clean` and `clean_cell` before front matter and table rows
  (`oomm.sh:21-22`); JSON through `jq --arg`.
- **The pull request check trusts only the default branch** for its scripts, configuration and roster
  (`SETUP.md:182-185`), so a pull request can't approve itself.
- **Timeouts on every network call**: tracker `--connect-timeout 5 --max-time 15` (`tracker.sh:144`),
  update check `--max-time 5` (`lib.sh:185`), webhooks `-m 15` (`notify.sh:80`). The tracker never blocks
  the process (`PROCESS.md:106-107`).
- **Verified installs.** The installer accepts a release archive only if it matches `SHA256SUMS`, and the
  attestation with `OOMM_REQUIRE_ATTESTATION=1` (`install.sh:31`, `SETUP.md:40-58`). Releases are built
  only by `release.yml`; never publish one by hand (CONTRIBUTING.md).
- **Minimal workflow permissions**: `test.yml` has `contents: read` (`test.yml:9-10`); `release.yml`
  adds only what publishing and attestation need (`release.yml:9-12`).
- **Runtime dependencies** are `bash`, `git`, `jq` and optionally `curl` and `gh`; the npm package has no
  dependencies (`package.json`).
- **No email addresses** in messages or on the dashboard: names only (`SETUP.md:369-370`, `SETUP.md:394`).
- Vulnerabilities are reported privately (SECURITY.md).

## 4. API and interface design
Oomm's interfaces are the `oomm.sh` commands, `.oomm/config.json`, the work item files, the hook
input and output formats of each AI tool, and the generated tool files.

Project-specific:
- **Backward compatible within a major version** (semantic versioning, CONTRIBUTING.md). A major release
  is one projects must act on when they upgrade.
- **Upgrades keep each project's files.** `install.sh --upgrade` replaces only what `owned()` lists
  (`install.sh:130`) and adds new settings to `config.json` without changing existing ones. A renamed or
  removed setting needs an **Upgrade notes** entry (CONTRIBUTING.md).
- **Every command has help** from `usage` (`oomm.sh:1187`): `<command> --help` or `help <command>`
  (`oomm.sh:1265-1275`). A value that starts with `--` is refused (`no_flag`, `oomm.sh:23`).
- **A new setting** gets its default in `template/.oomm/config.json`, a rule in `cmd_validate`
  (`oomm.sh:1023`) where it can be wrong, and a question in `template/.oomm/init-questions.json` if people
  choose it (`tests/init.sh:7-10` checks that file against every preset).
- **Fixed locations:** `docs/` and `docs/work/<id>/` can't move; hooks, checks and skills rely on them
  (`SETUP.md:176-178`).
- A new AI tool's hook format goes through the one adapter `hooks/run.sh` (`template/.oomm/TOOLS.md:15`) and gets a
  test in `tests/tools.sh`.

## 5. Data and migrations
Oomm's data is Markdown with front matter (work items, docs pages), `log.md` tables and `config.json`.

Project-specific:
- **`log.md` is written only by `oomm.sh`**, one row per change, stamped in UTC to the minute
  (`now_utc`, `lib.sh:87`); readers still accept older date-only rows (CHANGELOG v1.2.7). It merges with
  git's union driver (`PROCESS.md:96-97`).
- **Front matter values are single lines**, read by `fm` (`lib.sh:295`); `sources` is a comma-separated
  list of paths (`oomm.sh:962`).
- **Registers are one file per entry** with dated names; index tables are generated by `oomm.sh index`,
  never edited by hand (`docs/README.md`).
- **Migrations happen on upgrade**: new config keys are added with their defaults; existing values are
  never rewritten (CONTRIBUTING.md).

## 6. Observability and operability
Oomm is a command-line tool and CI scripts: there are no services, metrics or traces.

Project-specific:
- Errors go to stderr prefixed `oomm:` (`oomm.sh:13`); non-blocking problems are warnings, for example
  `tracker:` (`PROCESS.md:106-107`); a failed Slack or Teams post never fails the check (`SETUP.md:392`).
- `oomm.sh doctor` reports a clone's health: prerequisites, git hook, tool files, signing, tokens, newer
  release (`tools.sh:522`, `tools.sh:543`).
- The PR check explains each failure on the pull request (`.github/workflows/oomm.yml:85`).

## 7. Performance and reliability
Project-specific:
- **Hooks run on every prompt and tool call**, so keep their work small. Work items on other branches come
  from a cache (`cache_file`, `oomm.sh:596`).
- `oomm.sh related` stays under 2 seconds for 200 past items and 100 pages (`tests/related.sh:105-123`).
- A slow or failing tracker is skipped for the rest of the command after one failure (`SETUP.md:308-310`).
- Other performance targets: Unknown — ask tech-lead.

## 8. User interface
Project-specific:
- The only page is the dashboard (`template/.oomm/dashboard.html`, written by `status --html`): one file
  that loads nothing from the internet and shows names, not email addresses (`SETUP.md:367-370`). Its
  filters have `aria-label`s (`dashboard.html:67-69`); no accessibility target is written down.
- Everything else people see is text in the terminal or the AI tool: see *Messages people read* in §1.

## 9. Documentation
- Architecture decisions as ADRs in `docs/adr/`; architecture and flows in `docs/architecture/`, as
  Mermaid.
- The knowledge base in `docs/` (map: `docs/README.md`) is updated **in the same change** as the code it
  describes. Every living page has `owner`, `sources` and `last_reviewed` front matter; cite code as
  `path:line`.

Project-specific:
- **Edit the product in `template/`.** The root `.oomm/`, `.agents/`, `.claude/` and `AGENTS.md` are this
  repository's own installed copy (`CLAUDE.md`); they change by upgrading it (as in work item
  `2026-12-09-upgrade-root-oomm`).
- **Edit only the sources** (`template/AGENTS.md`, `template/.agents/skills/`, `template/.oomm/agents/`),
  then run `bash .oomm/oomm.sh tools sync` from `template/` (CONTRIBUTING.md). Never hand-edit a file in
  `generated.txt` (`template/.oomm/generated.txt:1`); `tools check` fails if one is stale
  (`tests/run-all.sh:7`).
- **User docs** change with the behaviour they describe: `README.md`, `SETUP.md`, `USE-CASES.md`,
  `template/.oomm/PROCESS.md`, `template/.oomm/TOOLS.md`, and `guide/` where it applies.
- **CHANGELOG.md**: each release has a section `## vX.Y.Z (YYYY-MM-DD)` written for the teams who use Oomm,
  with **Upgrade notes** when they must act. The version is in `template/.oomm/VERSION` and `package.json`;
  a test and the release workflow check they match and that the section exists (`tests/install.sh:65-70`,
  `release.yml:19-25`). `.oomm/config.json` asks for the changelog to be updated in each PR.

## 10. Source control and collaboration
- One work item per branch. Small PRs that do one thing.
- Push the branch early and at every handoff, so `oomm-status` shows the work.
- The PR description links the work item folder and says how it was tested.
- No force-push to shared branches.

Project-specific:
- `main` accepts only pull requests that pass the `test` workflow on Linux and macOS, have the maintainer's
  approval and have no unresolved conversations; a first PR from a fork waits for the maintainer to
  approve the run (CONTRIBUTING.md).
- Open an issue first for bigger changes (a new stage, a new tool, how approvals work) (CONTRIBUTING.md).
- Branch names follow `source_control.branch_names` in `.oomm/config.json`.
- Commit messages: `.oomm/config.json` says Conventional Commits, but recent history uses
  `<work item title>: <what changed>` (for example `Release 1.2.8: version and changelog`). Which one
  applies: Unknown — ask tech-lead.
- Releases: tag `vX.Y.Z` on `main` after the version and changelog are merged; `release.yml` does the rest
  (CONTRIBUTING.md, *Making a release*).

## Definition of Ready (before implement)
- [ ] Requirement is clear; open questions are answered.
- [ ] Acceptance criteria are testable (features), or the bug is reproduced (bugs).
- [ ] Plan and implementation plan are approved (where the tier has them).
- [ ] The plan names the tests to add or change and the docs affected (*Knowledge base impact*).

## Definition of Done (before the release is approved)
- [ ] Every acceptance criterion passes, with evidence in `qa.md`.
- [ ] Tests written with the code; `bash tests/run-all.sh` passes, including shellcheck and the routing
      evals, on bash 5 and on bash 3.2 (`OOMM_TEST_BASH=/bin/bash`, or the macOS CI job).
- [ ] `tools check` clean: generated tool files regenerated with `tools sync`, none edited by hand.
- [ ] Review approved with no open blocking findings; security review passed where the tier has it.
- [ ] Docs updated: user docs, `PROCESS.md`/`TOOLS.md`, ADRs, CHANGELOG (with upgrade notes when
      projects must act), as they apply.
- [ ] Knowledge base updated as listed in the plan; `oomm.sh drift` clean or each item explained.
- [ ] Upgrades keep projects' files; new settings have defaults and validation.
- [ ] No secrets, debug code, commented-out code or untracked `TODO`s.
- [ ] Code committed before the release approval; CI is green on the PR.
