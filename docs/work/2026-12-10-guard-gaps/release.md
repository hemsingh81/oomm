# Release: Shell guard misses the clobber redirect, home and symlinked paths, and work items replaced through folders

## Change summary
The shell guard (`guard-bash.sh`) and edit guard (`guard-edit.sh`) now judge the file the shell will
really write: `>|`, `>!`, `>>|`, `>>!` and `>&file` are redirects; `~` and `$HOME` are the home folder;
paths are resolved through symlinks and letter case before "inside the repository" is decided; folders and
globs are judged by what they hold or match; `cp`/`mv`/`install`/`ln` into folders, `git checkout`/`restore`
of folders, and removing, moving or creating a work item folder are handled; `work.md` is matched in any
spelling the shell reads as `work.md`. Known issue items 1–4 and 6–8 are fixed.

## Definition of Done
- [x] Fix as planned (plan.md), test first: e2e 277 → 391, every new "now blocked" case failed on the old guard
- [x] Review approved in round 5 (review.md; findings of rounds 1–4 fixed, test first)
- [x] QA passed (qa.md): 140 criteria probes, no regressions, all suites pass on bash 3.2
- [ ] CI green on the pull request (Ubuntu bash 5 with shellcheck, macOS bash 3.2)
- [x] Docs: known issue (fixed items, remaining items 5 and 9–18), flow page, data model, overview,
      test strategy, CHANGELOG (fixes and the new wrong blocks), improvement logged for the cost of many targets

## For the approver
- **Departures from the plan** (work.md *Context and decisions*): a branch that exists only on a remote
  counts as a branch for `git checkout`; the after-a-`cd` message is reworded; new helpers sit at the end
  of `lib.sh`.
- **New wrong blocks** (listed in the CHANGELOG): `rm -rf` or `touch` of a folder holding work items,
  `git checkout`/`restore` of such a folder while a `work.md` in it is uncommitted, a quoted or `$'…'`
  name with escapes, `exec >&"$fd"`, a folder copied with `mv`/`cp -R` into `docs/work/` from a source
  that doesn't exist yet.
- **Still open** (known issue): a `cd` the guard can't see; a symlink made earlier in the same command;
  folder forms after a `cd`; commands that change files without naming them; zsh glob qualifiers;
  `--pathspec-from-file`; a tracked file matching an ignore rule; a new Kelvin-sign `worK.md`; a raw
  U+0001 byte; `..` inside a brace list past the budget.
- **Performance:** single targets within +20 ms of main (most faster); 64 brace words per command at most;
  a 1000-file glob about 0.3–0.4 s.

## Version and changelog
CHANGELOG Unreleased; ships in the next version. No npm publish or tag until asked.

## Rollout
Merge to main; projects get it with `oomm.sh upgrade` after the next release. This repository's root
`.oomm` updates with that upgrade.

## Rollback
Revert the merge commit.

## Approval
Recorded by `oomm.sh approve`, not here.
