---
id: 2026-12-09-shell-guard-misses-and-misjudges-targets-and-bare-
title: Shell guard misses the clobber redirect and misjudges home-folder targets and folder checkouts
severity: low
status: open              # open | workaround | fixed | wont-fix
owner: Hem Singh <hemsingh81@gmail.com>
created: 2026-12-09
found_in: v1.2.8
work_item:                # docs/work/<id>/ once someone picks it up
sources: template/.oomm/hooks/guard-bash.sh
---

# Known issue: Shell guard misses the clobber redirect and misjudges home-folder targets and folder checkouts

## What happens
Found during the review of `docs/work/2026-12-09-guard-cd-paths/`. All of these are already on `main` (v1.2.8):
1. **`>|` is not seen.** The redirect pattern in `list_targets` doesn't match the clobber form, so
   `echo x >| src/a.js` is let through where code is blocked.
2. **`~` targets aren't expanded.** `emit` passes `~/x.js` through, and the main loop then treats it as
   relative (`$PWD/~/x.js`). A write to the home folder is blocked as if it were code here (a wrong
   block). Worse, `normpath` cancels the `~` against a following `..`. So
   `echo x > ~/../../<path of the repository without its leading />/src/a.js` is judged as outside the
   repository and allowed, though the shell writes `<repo>/src/a.js`.
3. **A bare folder in `git checkout -- docs` is blocked.** The folder name is judged as a code file.
4. **`git checkout -- .` at the repository root is let through.** `.` normalises to the root itself,
   which fails the "inside the repository" match in the main loop, so every uncommitted code change can
   be discarded where code is blocked.
5. **A `cd` the guard can't see.** `eval 'cd docs'`, a backtick that prints `cd`, a shell function that
   changes folder (such as zoxide's `z`), or a `cd` built at run time from a variable or an expansion
   (`x=c; $x"d" docs`, `$(printf c)d docs`, `${1}d docs`, ANSI-C quoting such as `$'\x63d' docs`) aren't
   recognised as a `cd`, so later relative writes are judged in the starting folder. Writes inside `eval`
   strings aren't seen either. Parsing these is out of reach for a guard rail.
6. **`work.md` replaced through a folder.** `cp /tmp/work.md docs/work/<id>/`, `mv /tmp/work.md
   docs/work/<id>` and `git checkout -- docs/work/<id>` are judged by the folder, not the `work.md` inside
   it. A `docs/` folder is always editable, so in every phase they can overwrite an item's records from
   the shell (found in review of 2026-12-09-guard-cd-paths, round 10).
7. **Case and globs on macOS.** On a case-insensitive file system, `echo x >> docs/work/<id>/WORK.md`
   or the glob `docs/work/<id>/work.m*` reaches `work.md` without matching the refusal.
8. **A symlinked spelling of the repository path.** "Inside the repository" compares text, so a target
   written through a symlink (`/tmp/…` when the repository is `/private/tmp/…`, or the reverse; any
   repository behind a symlink) is judged as outside it and allowed (found in review of
   2026-12-09-guard-cd-paths, round 13).

## Who is affected, and how badly
Items 1, 2, 4, 5, 6, 7 and 8 are narrow ways past the guard; 6 and 7 can rewrite a work item's records. The
git pre-commit hook and the PR check still catch hand approvals and tier changes, not every record edit.
Items 2 (home folder) and 3 are also wrong blocks; they cost a retry.

## How to reproduce
Feed each command to `.oomm/hooks/guard-bash.sh` on a branch with no work item: 1 and 4 exit 0, and
2 and 3 exit 2. For 5 to 7, the commands above exit 0 where the plain form is refused.

## Workaround
For 2, write the absolute home path. For 3, name the files rather than the folder.

## Cause (if known)
1. The pattern `[0-9]?>>?` has no `|` alternative.
2. Leading `~` is never expanded to `$HOME` before `normpath`.
3. Folders aren't told apart from files before `edit_allowed`.
4. The match `"$ROOT"/*` leaves out the root itself.
