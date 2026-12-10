---
id: edit-guard-and-pr-check
title: Edit guard and PR check
owner: tech-lead
last_reviewed: 2026-12-10
sources: template/.oomm/lib.sh, template/.oomm/hooks/run.sh, template/.oomm/hooks/guard-edit.sh, template/.oomm/hooks/guard-bash.sh, template/.oomm/hooks/check-on-stop.sh, template/.oomm/githooks/pre-commit, template/.oomm/ci/oomm-pr-status.sh, template/.github/workflows/oomm.yml
status: draft
---

# Flow: Edit guard and PR check

**Trigger:** an AI tool is about to edit a file or run a shell command; someone runs `git commit`; a pull
request is opened or pushed. · **Outcome:** a code change goes through only if a work item on the branch
allows it. All three places call the same rule, `edit_allowed` (`template/.oomm/lib.sh:446-501`).

```mermaid
sequenceDiagram
  participant T as AI tool
  participant H as run.sh pre-tool
  participant G as guard-edit or guard-bash
  participant L as lib.sh edit_allowed
  participant P as git pre-commit
  participant CI as PR check
  T->>H: tool name and arguments
  H->>H: classify as edit or shell, list target paths
  H->>G: one call per path, or the command
  G->>G: work.md protected fields? shell target parsing
  G->>L: edit_allowed relpath
  L-->>G: allowed, or the reasons
  G-->>H: exit 0, or exit 2 with reasons
  H-->>T: allow, or deny in the tool's format
  Note over T,P: whatever tool or person made the change
  P->>L: edit_allowed for each staged file
  P->>P: hand-made approvals or tier changes? records consistent?
  P-->>T: commit refused with reasons, exit 1
  Note over P,CI: git commit --no-verify skips the hook, not CI
  CI->>CI: changed files minus exempt paths
  CI->>CI: release approved, code unchanged since?
  CI->>L: edit_allowed for each code file
  CI->>CI: new approvals vs default-branch roster, records, tool files, drift
  CI-->>T: status comment, check fails or passes
```

## The rule (`edit_allowed`)
| # | Rule | Code |
|---|------|------|
| 1 | Path is normalised; anything outside the project is allowed | `template/.oomm/lib.sh:450-451` |
| 2 | Exempt paths are always allowed: `docs/`, `.oomm/`, `.agents/`, each AI tool's folder, parts of `.github/`, `.gitattributes`, root `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `README.md`, `CHANGELOG.md` | `template/.oomm/lib.sh:22-24`, `:452` |
| 3 | Not a git repository: allowed | `template/.oomm/lib.sh:453` |
| 4 | No active item, but done items on the branch: blocked, saying the item is done (and frozen if its release was approved) and how to reopen | `template/.oomm/lib.sh:456-469` |
| 5 | No item at all: blocked, "No active work item for branch …" | `template/.oomm/lib.sh:470-471` |
| 6 | Tier with a path rule (`test`, default test-file regex) may change only matching files | `template/.oomm/lib.sh:479-484`, `:34`, `:115-121` |
| 7 | Tier without `implement`: `spike` may change code, others (initiative) never | `template/.oomm/lib.sh:485-488` |
| 8 | Release approved: code frozen (CI sets `OOMM_IGNORE_FREEZE=1` and checks the freeze itself) | `template/.oomm/lib.sh:489-491` |
| 9 | Every gate before `implement` must be `true` | `template/.oomm/lib.sh:492-495` |
| 10 | Several items on one branch: any blocking item wins over one that allows | `template/.oomm/lib.sh:473-474`, `:497-500` |

## Steps
| # | Step | Code | Notes |
|---|------|------|-------|
| 1 | Generated hook configs send edit and shell tools to `run.sh <flavour> pre-tool` | `template/.oomm/tools.sh:116`, `:169-174`, `:196-204`, `:217-223` | One matcher list covers every tool's names |
| 2 | `run.sh` classifies the tool and collects every path, including files named in a patch | `template/.oomm/hooks/run.sh:86-102`, `:123-142` | Unknown tool: allowed |
| 3 | `guard-edit.sh`: the path is resolved first (`physpath`, `in_root`: a symlinked spelling of the project, a symlink inside it, another letter case on a case-insensitive file system; a symlink is judged as itself and as its target). `work.md` (any letter case) can't be created by hand, and new lines setting protected fields are refused | `template/.oomm/hooks/guard-edit.sh:19-52`, `template/.oomm/lib.sh:507-558` | Then rule above (`:54-57`) |
| 4 | `guard-bash.sh`: strips heredocs and quoted text, substitutes simple variables, rewrites `>\|`, `>!`, `>>\|`, `>>!` and `>&file` as plain redirects, finds write targets of `>`, `sed -i`, `tee`, `cp`, `mv`, `rm`, `touch`, `patch`, `git apply/checkout/restore/stash`. `~/…` and `$HOME/…` are the home folder (any file if the command could change `HOME`; `~user` any file). `cp`/`mv`/`install`/`ln` into a folder write `<folder>/<name>` (`-t` too; a copied folder's contents make the folder itself a target, and so does one source into a `<folder>/` that doesn't exist yet, where it lands), and `mv`'s sources are targets; where a folder (or a source that could be one) lands from `mv`, `ln` or `cp -R` is marked so it can't be `docs/work` or `docs/work/<x>`. Targets are read as the shell reads them (`wor\k.md`, `work.md""`, `$'work.md'`, `$"work.md"`; a `$'…'` with escapes is any file, its unread part any name). `git checkout`/`restore` operands are paths whether or not they exist (patterns: the repository folder), except checkout's first operand when it names a branch or commit (never a glob), which is the source; `git restore --staged` without `--worktree` writes no file, and with it and no source restores from `HEAD`; unique prefixes of the long options (`--so=`, `--st`, `--wo`) count. After a `cd`, `pushd` or `popd` anywhere in the command, every relative target counts as "any file" (the guard doesn't follow the `cd`; the block message asks for an absolute path), or is refused in every phase when its name could be a `work.md` | `template/.oomm/hooks/guard-bash.sh:22-301` (`emit` `:103`, `is_rev` `:133`, `may_be_folder` `:141`) | Fast exit when nothing can write (`:79`); a command holding a `\001` byte (the parser's record separator) also counts as "any file" (`:24-27`) |
| 5 | Shell targets, each resolved like the edit guard's: files outside the repository (temp dirs, the home folder) and git-ignored files allowed; `work.md` in any letter case refused (after a `cd` too), and an existing one, or an item folder, under any spelling the file system folds to it (`K`, U+212A, for `k` on APFS); a folder is judged by what it holds: the repository folder (or one containing it) counts as code, a folder holding work items (`docs`, `docs/work`, `docs/work/<id>`) is refused in every phase except a `git checkout`/`restore` that changes no uncommitted `work.md` (staged or not, when it restores from a commit), any other folder as a file inside it. A folder landing at `docs/work` or `docs/work/<x>` is refused in every phase. A glob (comma lists in braces expanded, other braces, and a list holding `${…}`, read as one `*`) is also judged by the existing paths it matches (any letter case) that could be refused; with `**`, its literal folder is a target too. The brace lists of one command expand to 64 words at most, together; a list not expanded (past that, or over 64 words) is judged as written and with each list read as `*`. Many paths are judged cheaply: folders resolved once, one `git check-ignore` for a list's words, and `edit_allowed`'s answer shared by paths that match the same path rules. Patch-like commands checked as "any code file" | `template/.oomm/hooks/guard-bash.sh:302-552` (caches `:305-358`, `workmd_fs` `:375`, `judge_folder` `:381`, `judge` `:415`, `expand_braces` `:449`, `judge_glob` `:470`, `glob_matches` `:493`) | |
| 6 | Verdict in each tool's format: exit 2, or JSON deny for Copilot, Cursor, Antigravity | `template/.oomm/hooks/run.sh:32-48` | |
| 7 | Stop hook keeps the assistant going while records are inconsistent | `template/.oomm/hooks/run.sh:143-147`, `template/.oomm/hooks/check-on-stop.sh:18-66` | |
| 8 | `oomm.sh setup` installs the git hook per clone (`core.hooksPath = .oomm/githooks`) | `template/.oomm/tools.sh:499-507` | Another hooks manager: prints the line to add |
| 9 | Pre-commit: skip during a merge; `edit_allowed` on each staged file | `template/.oomm/githooks/pre-commit:11-19` | |
| 10 | Pre-commit: tier change without a `Retiered from` log row, or a new approval without an `Approved by` log row (or any, with `approvals_via_pr`), is refused | `template/.oomm/githooks/pre-commit:21-51` | Expedited approvals left to CI (`:42`) |
| 11 | Pre-commit: records check (Handoff placeholder ignored) | `template/.oomm/githooks/pre-commit:61` | |
| 12 | CI job checks out the default branch (scripts, roster, config) and the PR head | `template/.github/workflows/oomm.yml:74-97` | No Oomm on default branch: passes |
| 13 | PR check: skip listed dependency bots; code = changed files minus exempt paths | `template/.oomm/ci/oomm-pr-status.sh:18-26` | |
| 14 | Release gate is the merge approval: code can't merge until it is approved, nor change after (commit-level check from the approving commit) | `template/.oomm/ci/oomm-pr-status.sh:38-55` | |
| 15 | All items done: no per-file check, but code must be unchanged since release approval or since the item moved to `done`; path rules still apply | `template/.oomm/ci/oomm-pr-status.sh:60-85` | |
| 16 | Otherwise `edit_allowed` per code file | `template/.oomm/ci/oomm-pr-status.sh:87-97` | |
| 17 | Every approval new in this PR: role from default-branch roster, distinct approver, relay visibility, signatures, `/oomm` comment if required | `template/.oomm/ci/oomm-pr-status.sh:99-274` | |
| 18 | Warnings and further failures: large trivial item, records check, tool files out of date, docs drift | `template/.oomm/ci/oomm-pr-status.sh:276-305` | |
| 19 | Post or update one status comment; exit 1 on failure | `template/.oomm/ci/oomm-pr-status.sh:307-320` | |

## Failure handling
| What fails | What happens | What the user sees |
|------------|--------------|--------------------|
| `jq` missing | Tool hooks and pre-commit allow, with a message | "Oomm hooks need jq …" (`run.sh:24`); pre-commit skipped (`pre-commit:10`) |
| Input or command can't be parsed | Allowed: guard rail, not a sandbox | Nothing (`run.sh:19`, `guard-bash.sh:9-11`) |
| `git commit --no-verify` | Hook skipped | The PR check still applies the same rules (`pre-commit:4`, `:69`) |
| Comment can't be posted (fork PR, read-only token) | Check result still set by exit code | "(couldn't comment; forks get a read-only token)" (`oomm-pr-status.sh:317`) |
| Base branch can't be compared | Check fails | "Can't compare with origin/… (check out with fetch-depth: 0)" (`oomm-pr-status.sh:23-25`) |

## Related
[Gates and approvals](gates-and-approvals.md) · [Install, upgrade and release](install-upgrade-release.md)
(`tools sync`) · `template/.oomm/PROCESS.md` *Where the rules are enforced* · CI for other hosts:
`template/.oomm/ci/examples/`.
