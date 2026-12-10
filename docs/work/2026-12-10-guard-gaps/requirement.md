# Requirement: Shell guard misses the clobber redirect, home and symlinked paths, and work items replaced through folders

Known issue: `docs/known-issues/2026-12-09-shell-guard-misses-and-misjudges-targets-and-bare-.md`.

## Request
Hem, 2026-12-10: fix the gaps in that known issue, items 1, 2, 3, 4, 6, 7 and 8. Item 5 (a `cd` hidden in
`eval`, a backtick, a shell function or an expansion) stays a known issue and is out of scope.

## Problem or goal
`template/.oomm/hooks/guard-bash.sh` lists the files a shell command writes and judges each with the same
rule as the edit guard: code is blocked until the work item's approvals before `implement` are recorded,
`docs/` and the process files are always editable, and a work item's `work.md` is never written by the
shell (its phase and approvals change only through `oomm.sh`). Each item below either lets a write through
that should be judged (a way past the guard), or blocks a write that is allowed (a wrong block that costs a
retry). The goal: every listed form is judged as the shell will actually run it, or as "could be any file"
when the guard can't tell, without new wrong blocks on writes that are clearly docs.

## Constraints
- Bash 3.2 (macOS `/bin/bash`), BSD and GNU tools (`docs/engineering/standards.md`, lines 29–33).
- It is a guard rail, not a sandbox (`guard-bash.sh:6-7`): forms the guard can't parse stay allowed, and
  the git pre-commit hook and the PR check remain the backstop.
- The hook runs before every shell command, so the common case (nothing to write) must stay on the fast path
  (`guard-bash.sh:63`).
- Keep the rule from `docs/work/2026-12-09-guard-cd-paths/`: after a `cd`, a relative target is "could be
  any file" (or, for a name that is a `work.md`, refused in every phase).

## Bug details (bug)
- **Steps to reproduce:** a scratch repository made from `template/` (git init, `src/a.js`, `tests/a.test.js`,
  `docs/sub/n.md`, `.gitignore` with `dist/`, a symlink `docs/link -> ../src`, a tracked `deleted.js`
  deleted from the working tree, and an item `docs/work/F-1/work.md` that belongs to another branch, so
  the current branch has no work item and **code is blocked**). For the implement runs, a branch `impl`
  with an item `I-1` at `implement`, plan and implementation plan approved, so **code may change**. Each
  command is fed as `{"tool_input":{"command":…}}` on stdin to the fixture's `.oomm/hooks/guard-bash.sh`
  under `/bin/bash`, run from the repository folder with `CLAUDE_PROJECT_DIR` set to it. 2 = blocked,
  0 = allowed.
- **Expected and actual,** per item (the root is the fixture repository; `$P` is its physical path under
  `/private/tmp/…`, `$L` the same folder spelled through the `/tmp` symlink; `HOME` is `/Users/<me>`):

| # | Command | Code blocked: actual | Implement: actual | Expected |
|---|---------|---------------------|-------------------|----------|
| – | `echo x > src/a.js` (control) | 2 | 0 | 2 / 0 |
| – | `echo x >> docs/x.md` (control) | 0 | | 0 |
| – | `echo x >> docs/work/F-1/work.md` (control) | 2 | 2 (`I-1`) | 2 in every phase |
| 1 | `echo x >\| src/a.js`, `echo x 1>\| src/a.js`, `echo x >\|src/a.js` | 0, 0, 0 | | 2 |
| 1 | `echo x >>\| src/a.js` (zsh) | 0 | | 2 |
| 1 | `echo x >& src/a.js`, `echo x >&src/a.js` (stdout and stderr into a file) | 0, 0 | | 2 |
| 1 | `echo x >! src/a.js` (zsh clobber) | 2 (the target is read as a file named `!`) | | 2 |
| 1 | `echo x >\| docs/work/I-1/work.md`, `>&` and `>!` forms | | 0, 0, 0 | 2 |
| 2 | `echo x > ~/oomm-probe.txt`, `cp /tmp/x ~/oomm-probe.txt` (the home folder, outside the repository) | 2, 2 | | 0 |
| 2 | `echo x > ~/../../$P/src/a.js` (reaches the repository's `src/a.js`) | 0 | | 2 |
| 2 | `echo x >> ~/../../$P/docs/work/I-1/work.md` | | 0 | 2 |
| 2 | `echo x > ~+/src/a.js` (no `cd`: `~+` is the starting folder) | 2 | | 2 |
| 2 | `echo x > ~root/x.txt` | 2 | | 2 (can't tell: "any file") |
| 3 | `git checkout -- docs`, `git restore docs` | 2, 2 | | 0 |
| 3 | `git checkout -- docs/sub` | 0 | | 0 |
| 3 | `git checkout -- src` | 2 | | 2 |
| 4 | `git checkout -- .`, `git checkout .`, `git restore .`, `git restore -- .` | 0, 0, 0, 0 | | 2 |
| 4 | `git checkout -- .` | | 0 | 0 while no `work.md` has uncommitted changes |
| 4 | `rm -rf $P` (the repository folder by its absolute path) | 0 | | 2 |
| 4 | `git checkout -- src/*.js` (a glob), `git checkout -- deleted.js` (a deleted tracked file) | 0, 0 | | 2 |
| 6 | `cp /tmp/work.md docs/work/F-1/`, `cp /tmp/work.md docs/work/F-1`, `mv /tmp/work.md docs/work/F-1` | 0, 0, 0 | | 2 |
| 6 | `cp -R /tmp/evil/ docs/work/F-1`, `cp -R /tmp/evil/. docs/work/F-1` (contents into the folder) | 0, 0 | | 2 |
| 6 | `cp -t docs/work/F-1 /tmp/work.md` (GNU) | 0 | | 2 |
| 6 | `git checkout -- docs/work/F-1`, `git checkout HEAD~1 -- docs/work/F-1` | 0, 0 | | 2 when it would change `work.md` |
| 6 | `cp /tmp/work.md docs/work/I-1/`, `cp -t …`, `cp -R /tmp/evil/ …`, `git checkout HEAD~1 -- docs/work/I-1` | | 0, 0, 0, 0 | 2 |
| 6 | `rm -rf docs/work/F-1`, `rm -rf docs/work/I-1`, `mv docs/work/I-1 /tmp/` (an item removed) | 0 | 0, 0 | 2 |
| 6 | `mv src/a.js /tmp/` (a code file moved out of the repository) | 0 | | 2 |
| 7 | `echo x >> docs/work/F-1/WORK.md` (same file on a case-insensitive file system) | 0 | | 2 |
| 7 | `echo x >> docs/work/F-1/work.m*`, `sed -i '' 's/a/b/' docs/work/F-1/w*`, `… docs/work/F-1/{work,x}.md`, `echo x >> docs/**/work.md` | 0, 0, 0, 0 | | 2 |
| 7 | the same `WORK.md`, `work.m*` and `w*` forms on `I-1` | | 0, 0, 0 | 2 |
| 7 | `cd docs/work/I-1 && echo x >> WORK.md`, `cd docs/work/I-1 && echo x >> w*` | | 0, 0 | 2 |
| 7 | `cd docs/work/I-1 && echo x >> work.md` (control, fixed by the previous item) | | 2 | 2 |
| 8 | `echo x > $L/src/a.js` (repository spelled through `/tmp`) | 0 | | 2 |
| 8 | `echo x > $P/src/a.js` (control) | 2 | | 2 |
| 8 | `echo x > /PRIVATE/tmp/…/repo/src/a.js` (another case of the same path on APFS) | 0 | | 2 |
| 8 | `echo x >> $L/docs/work/F-1/work.md` | 0 | 0 (`I-1`) | 2 |
| 8 | `echo x > docs/link/a.js` (a symlink inside the repository, `docs/link -> ../src`) | 0 | | 2 |
| 8 | Run from `$L` with `CLAUDE_PROJECT_DIR=$L` (the hook's `$PWD` is the logical path; the root from git is the physical one): `echo x > src/a.js`, `sed -i "" s/a/b/ src/a.js`, `echo x >> docs/work/F-1/work.md` | 0, 0, 0 | | 2, 2, 2 |
| 8 | Run from `$P` with `OOMM_ROOT=$L` (what `run.sh:22` sets when the project folder is spelled through a symlink): `echo x > src/a.js`, `echo x >> docs/work/F-1/work.md` | 0, 0 | | 2, 2 |

  The rows marked (zsh) matter because Claude Code runs commands in the user's shell, which is zsh on
  macOS.
- **Evidence:** the exit codes above are pasted from the runs on 2026-12-10 (two files of probes, one per
  fixture branch, plus the two root-spelling runs). The same three spellings also pass the edit guard
  (`guard-edit.sh`): a `file_path` through `$L`, a `WORK.md` with `plan_approved: true`, and
  `docs/link/a.js` each exit 0 where the physical `src/a.js` exits 2.
- **Environment / version:** macOS (Darwin 25.6, APFS, case-insensitive), `/bin/bash` 3.2.57, `template/`
  at `main` e955ac7 (`guard-bash.sh` last changed in f961a1f), package version 1.2.8 plus Unreleased.

### What the reproduction adds to the known issue
- Item 1 is wider than `>|`: `>&file`, and zsh's `>>|`, `>!` and `>>!`, are missed too. The cause in the
  known issue ("the pattern has no `|` alternative") is incomplete: the command is split at every `|`
  and `&` (`guard-bash.sh:88`) before the redirect pattern (`:96`) runs, so changing the pattern alone
  can't see them.
- Item 4 also covers the root written as an absolute path (`rm -rf $P`), and the `git checkout`
  operand rule skips any path that doesn't exist as written (globs, deleted tracked files).
- Item 6 also covers `cp -t`, contents copied into a folder (`src/` and `src/.`), removing an item folder
  (`rm -rf`, `mv` away), and `mv` sources in general (a `mv` deletes its source; only the destination is
  judged today).
- Item 8 is not only a typed symlinked path: when the project folder is opened through a symlink, the
  hook's `$PWD` or `OOMM_ROOT` uses that spelling while git's top level is the physical one, so **every
  relative write is allowed**, `work.md` included. It also covers symlinks inside the repository and a
  different letter case of the repository path.
- Items 7 and 8 apply to the edit guard as well (see open question 1).

## Open questions
| # | Question | Answer |
|---|----------|--------|
| 1 | The edit guard (`guard-edit.sh:19-27`) has the same text comparison (item 8) and the same case-sensitive `work.md` match (item 7). Fix it in this item with the same helper? Recommended: yes, it's a few lines and the Edit tool is the main way files change. | |
| 2 | The reproduction found more ways past the guard in the same code paths (listed above under *What the reproduction adds*). Fix them here? Recommended: yes; `plan.md` covers them. | |
