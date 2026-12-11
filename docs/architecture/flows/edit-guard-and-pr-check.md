---
id: edit-guard-and-pr-check
title: Edit guard and PR check
owner: tech-lead
last_reviewed: 2026-12-12
sources: template/.oomm/lib.sh, template/.oomm/hooks/run.sh, template/.oomm/hooks/guard-edit.sh, template/.oomm/hooks/guard-bash.sh, template/.oomm/hooks/check-on-stop.sh, template/.oomm/githooks/pre-commit, template/.oomm/ci/oomm-pr-status.sh, template/.github/workflows/oomm.yml
status: draft
---

# Flow: Edit guard and PR check

**Trigger:** an AI tool is about to edit a file or run a shell command; someone runs `git commit`; a pull
request is opened or pushed. · **Outcome:** a code change goes through only if a work item on the branch
allows it. All three places call the same rule, `edit_allowed` (`template/.oomm/lib.sh:454-507`).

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
| 1 | Path is normalised; anything outside the project is allowed | `template/.oomm/lib.sh:456-457` |
| 2 | Exempt paths are always allowed: `docs/`, `.oomm/`, `.agents/`, each AI tool's folder, parts of `.github/`, `.gitattributes`, root `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `README.md`, `CHANGELOG.md` | `template/.oomm/lib.sh:22-24`, `:458` |
| 3 | Not a git repository: allowed | `template/.oomm/lib.sh:459` |
| 4 | No active item, but done items on the branch: blocked, saying the item is done (and frozen if its release was approved) and how to reopen | `template/.oomm/lib.sh:462-475` |
| 5 | No item at all: blocked, "No active work item for branch …" | `template/.oomm/lib.sh:476-477` |
| 6 | Tier with a path rule (`test`, default test-file regex) may change only matching files | `template/.oomm/lib.sh:485-490`, `:34`, `:121-127` |
| 7 | Tier without `implement`: `spike` may change code, others (initiative) never | `template/.oomm/lib.sh:491-494` |
| 8 | Release approved: code frozen (CI sets `OOMM_IGNORE_FREEZE=1` and checks the freeze itself) | `template/.oomm/lib.sh:495-497` |
| 9 | Every gate before `implement` must be `true` | `template/.oomm/lib.sh:498-501` |
| 10 | Several items on one branch: any blocking item wins over one that allows | `template/.oomm/lib.sh:479-480`, `:503-506` |

## Steps
| # | Step | Code | Notes |
|---|------|------|-------|
| 1 | Generated hook configs send edit and shell tools to `run.sh <flavour> pre-tool` | `template/.oomm/tools.sh:116`, `:169-174`, `:196-204`, `:217-223` | One matcher list covers every tool's names |
| 2 | `run.sh` classifies the tool and collects every path, including files named in a patch | `template/.oomm/hooks/run.sh:86-102`, `:123-142` | Unknown tool: allowed |
| 3 | `guard-edit.sh`: the path is resolved first (`physpath`, `in_root`: a symlinked spelling of the project, a symlink inside it, another letter case on a case-insensitive file system; a symlink is judged as itself and as its target). `work.md` (any letter case, and with the letters APFS folds to `k` and `s`: U+212A, U+017F; `kfold`) can't be created by hand, and new lines setting protected fields are refused | `template/.oomm/hooks/guard-edit.sh:19-52`, `template/.oomm/lib.sh:514-566`, `kfold` `:61` | Then rule above (`:54-57`) |
| 4 | `guard-bash.sh`: one walk over the command (`PREP_AWK`) drops heredoc bodies, starting a heredoc only at a `<<` outside quotes, comments and arithmetic and not part of `<<<`; it also appends the readable command string of `bash`/`sh`/`zsh`/`dash`/`ksh -c` (also `"bash"`, `b\ash` or `/usr/bin/env bash`, after `--`, `--rcfile X` or `--init-file X`, and after wrappers, `xargs` or `find -exec`) and of `env -S` (also `-S'…'`, `-iS`, `-vS`, `--split-string`), and a heredoc fed to a shell with no script operand, as commands of their own, after a marker line that tells where they stand (`{}` and positional parameters in it are names made when the command runs). A second walk (`MASK_AWK`) lifts every `$( )`, backtick, `<( )` and `>( )`, quoted or not, out of its word as a command of its own, so a redirect inside `"$(…)"` is read, and masks quoted text. Values the guard can know are worked out (`resolve_known`): a variable set once in the command to a plain value by an assignment that surely runs (not after `&&`/`||`, in a pipeline, inside `( )`, a function body, `if`, `while`, `until`, `for` or `case`, or as a prefix `f=x cmd`; `time f=x` counts; `VAR_AWK`), for the uses after it, also in a lifted `$(…)` or a `-c` string that stands after it (quoted uses too; one also set by `read`, `IFS= read`, `getopts`, `mapfile`, `select` or `printf -v`, after keywords like `while !` too, stays unknown; `"$x"text` keeps `$x` a variable), `$TMPDIR`, `$PWD`, `$(pwd)` and `$(git rev-parse --show-toplevel)` (no `cd` in the command), `$(mktemp)` (a new name in the temp folder), values without `/` (`$$`, `$RANDOM`, `$((…))`, `$(date +FMT)`, `$(basename …)`: `*` in one path part), and a `for` loop over plain words or globs (the command using it repeated once per word, 64 copies at most in the whole command; past that a brace list of the words; in a loop's body the variable is that loop's words even when another loop sets it; a name it keeps is written braced, so `$HO$g` never becomes `$HOME`). It rewrites `>\|`, `>!`, `>>\|`, `>>!` and `>&file` as plain redirects, finds write targets of `>`, `sed -i`, `tee`, `cp`, `mv`, `rm`, `touch`, `patch`, `git apply/checkout/restore/stash`, `find`, after wrappers and their options (`sudo -u x`, `sudo --user x`, `nohup`, `nice -n 5`, `timeout 5`, `timeout --signal KILL 5`, `env -i`, `command -p`, `time -p`, `stdbuf -oL`, `exec -a`, and bundles whose last letter takes the next word: `env -iu X`, `sudo -nu root`, `timeout -vs KILL 5`), also named by a path (`/usr/bin/env`) or spelled `\nohup`; GNU `time -o <file>` and `--output` write their file (`-f`/`--format` take a value); GNU `xargs --eof` and `--max-lines` take a value only with `=`; `command -v` runs nothing; `env --chdir` and `sudo --chdir` count as a `cd`. Other programs that run a command (`chronic`, `ionice`, `flock`, `caffeinate`, `watch`, `parallel`) aren't read as wrappers. `xargs` runs its command (default `echo`) with input the guard can't know: a name made when the command runs, in place of `-I`'s string or as the last operand. `find` is judged by the files it could match (`find_targets`: one `git ls-files` of its start folders, kept by `-name`/`-iname`/`-type` given before the first action, in a plain AND chain; folders too for `-delete`, `-type d` and `-exec` of `rm` with `-r`/`-R`/`-d`/`--recursive`, `rmdir`, `mv`, `git mv`, `cp` with `-r`/`-R`/`-a` or `ln`; `~`, `$HOME/…` and `~+` start folders are resolved, and one it can't place is judged by its last part, at any depth): `-delete` writes them, `-exec`/`-execdir`/`-ok`/`-okdir` runs its command with `{}` standing for them, `-fprint*`/`-fls` write their file; `-L` judges the start folders as folders. `git stash` push (bare, `push`, `save`) writes the files that differ from `HEAD` within its pathspecs, and with `-u`/`-a` the untracked (and ignored) ones; a pathspec it can't read, or a `cd`, means the whole repository. `~/…` and `$HOME/…` are the home folder, matched as written (`$HO\ME` is not `$HOME`); where the guard can't place them (the command could change `HOME`, `~+` after a `cd`, `~-`, `~user`) they are names made when the command runs, judged by their last part. `cp`/`mv`/`install`/`ln` into a folder write `<folder>/<name>` (`-t` too; a copied folder's contents make the folder itself a target, and so does one source into a `<folder>/` that doesn't exist yet, where it lands), and `mv`'s sources are targets; where a folder (or a source that could be one) lands from `mv`, `ln` or `cp -R` is marked so it can't be `docs/work` or `docs/work/<x>`. Targets are read as the shell reads them (`wor\k.md`, `work.md""`, `$'work.md'`, `$"work.md"`; a `$'…'` with escapes is any file, its unread part any name). `git checkout`/`restore` operands are paths whether or not they exist (patterns: the repository folder), except checkout's first operand when it names a branch or commit (never a glob), which is the source; `git restore --staged` without `--worktree` writes no file, and with it and no source restores from `HEAD`; unique prefixes of the long options (`--so=`, `--st`, `--wo`) count. After a `cd`, `pushd` or `popd` anywhere in the command, every relative target counts as "any file" (the guard doesn't follow the `cd`; the block message asks for an absolute path), or is refused in every phase when its name could be a `work.md`. A shell function, alias, `source` or `.` counts as a `cd`, and after a `cd` removing, moving or copying a relative `.`, `..`, `docs`, `work` or an item id is refused in every phase. Command names are read as the shell reads them (`\rm`, `/bin/rm`, `s''ed`), git's global options (`-C`, `-c`, `--no-pager`) are skipped, and `git rm`/`mv`/`clean`/`reset --hard`/`--merge`/`--keep`, `git stash pop`/`apply` (the stash's paths), `patch`, `git apply` and `git am` (the paths in the patch) are judged by what they touch; `--pathspec-from-file` is the repository folder. Readable zsh glob syntax (groups, `^`, `#`, `~`, `<n-m>`) is read as `*`; redirect words aren't operands; a hard link's sources are targets, and a destination that doesn't exist yet is also judged as `<destination>/<name>`. A `git -C` folder the guard can't read (`"$PWD"`, `$(…)`), `--git-dir`, `--work-tree`, `GIT_DIR=` and `GIT_WORK_TREE=` count as a `cd`; after one, a relative `git checkout`/`restore` path that could be a folder holding work items (`.`, `..`, `docs`, `work`, an item id, a path through `..`, a glob or a name the guard can't read) is refused while any `work.md` differs from what it restores from. `$((…))` and `((…))` are read as arithmetic only when bash would (the first `(`'s `)` right before the last; else a subshell), with `$( )` and backticks inside them still read, and `<`/`>` inside arithmetic that holds no `$( )` or backtick aren't redirects. A `git rm` pattern is matched whole against the items' `work.md` paths (git's `*` crosses `/`), and with `-r` against `docs`, `docs/work` and the item folders too. the values of `install -m`/`-o`/`-g` and of `-S` aren't sources; a patch's hunk lines starting `---`/`+++` aren't file headers. Refused in every phase, with a message saying what to write instead: `eval`, a command name made when the command runs, a shell `-c` string it can't read (`bash -c "$CMD"`, `$'…'` with escapes, a substitution, more than three nested shells), a write through a link the same command makes, a patch it can't read, a zsh group it can't read, a raw `\001` or `\002` byte (`\002` starts every mark the guard makes for itself, so typed text never reads as one; in names read from a patch, `find` or git output these bytes are read as `?`), and `..` or `/` in a brace list past its budget | `template/.oomm/hooks/guard-bash.sh:32-2017` (`PREP_AWK` `:131`, `MASK_AWK` `:382`, `known` `:578`, `emit` `:727`, `is_rev` `:806`, `may_be_folder` `:814`, `patch_file` `:822`, `cap_paths` `:840`, `find_targets` `:936`, `VAR_AWK` `:1247`, `resolve_known` `:1408`, `list_targets` `:1503`, `one_part` `:1519`) | Fast exit when nothing can write (`:570`); a raw `\001` or `\002` byte is refused (`:36-42`) |
| 5 | Shell targets, each resolved like the edit guard's: files outside the repository (temp dirs, the home folder) and git-ignored files that aren't tracked allowed; `work.md` in any letter case refused (after a `cd` too), and an existing one, or an item folder, under any spelling the file system folds to it (`K`, U+212A, for `k` on APFS); a folder is judged by what it holds: the repository folder (or one containing it) counts as code, a folder holding work items (`docs`, `docs/work`, `docs/work/<id>`) is refused in every phase except a `git checkout`/`restore` that changes no uncommitted `work.md` (staged or not, when it restores from a commit), any other folder as a file inside it. A folder landing at `docs/work` or `docs/work/<x>` is refused in every phase. A glob (comma lists in braces expanded, other braces, and a list holding `${…}`, read as one `*`) is also judged by the existing paths it matches (any letter case) that could be refused; with `**`, its literal folder is a target too. The brace lists of one command expand to 64 words at most, together; a list not expanded (past that, or over 64 words) is judged as written and with each list read as `*`. Many paths are judged cheaply: folders resolved once, one `git check-ignore` for a list's words, and `edit_allowed`'s answer shared by paths that match the same path rules. Patch, stash and `find` paths are judged in one batch, capped at 1,000: past that, the `work.md` paths and the paths that are symlinks are still judged one by one, and the rest counts as code only if a path remains that is neither always editable nor untracked and git-ignored (`cap_rest`: one `grep`, one `git check-ignore`, one `git ls-files`). A name made when the command runs (an expansion the guard couldn't work out) is judged by its last part, the text after the last such expansion (`*` and that text when it has no `/`; any name inside a brace list): after an absolute folder outside the repository it is allowed (taken to stay there); otherwise it is refused in every phase when it could be a `work.md`, or, removed, moved or replaced, a folder that could hold work items (`.`, `..`, `docs`, `work`, an item id), and a `git checkout`/`restore` of one is refused while a `work.md` differs from what it restores from; else it counts as code (`rt_emit`) | `template/.oomm/hooks/guard-bash.sh:2018-2407` (caches `:2024-2097`, `workmd_fs` `:2098`, `judge_folder` `:2119`, `judge` `:2152`, `expand_braces` `:2186`, `judge_glob` `:2207`, `glob_matches` `:2232`, `through_link` `:2313`; `cap_rest` `:863`, `rt_last` `:1058`, `rt_emit` `:1097`) | |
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
| Input or command can't be parsed | Allowed: guard rail, not a sandbox, except the shapes the shell guard refuses (row 4) | Nothing (`run.sh:19`, `guard-bash.sh:19-26`) |
| `git commit --no-verify` | Hook skipped | The PR check still applies the same rules (`pre-commit:4`, `:69`) |
| Comment can't be posted (fork PR, read-only token) | Check result still set by exit code | "(couldn't comment; forks get a read-only token)" (`oomm-pr-status.sh:317`) |
| Base branch can't be compared | Check fails | "Can't compare with origin/… (check out with fetch-depth: 0)" (`oomm-pr-status.sh:23-25`) |

## Related
[Gates and approvals](gates-and-approvals.md) · [Install, upgrade and release](install-upgrade-release.md)
(`tools sync`) · `template/.oomm/PROCESS.md` *Where the rules are enforced* · CI for other hosts:
`template/.oomm/ci/examples/`.
