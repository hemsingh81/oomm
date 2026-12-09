---
id: 2026-12-09-shell-guard-misses-and-misjudges-targets-and-bare-
title: Shell guard misses >/ and misjudges ~ targets and bare-folder git checkout
severity: low
status: open              # open | workaround | fixed | wont-fix
owner: Hem Singh <hemsingh81@gmail.com>
created: 2026-12-09
found_in: v1.2.8
work_item:                # docs/work/<id>/ once someone picks it up
sources: template/.oomm/hooks/guard-bash.sh
---

# Known issue: Shell guard misses >/ and misjudges ~ targets and bare-folder git checkout

## What happens
Found during the review of `docs/work/2026-12-09-guard-cd-paths/`. All three are already on `main` (v1.2.8):
1. **`>|` is not seen.** The redirect pattern in `list_targets` doesn't match the clobber form, so
   `echo x >| src/a.js` is let through where code is blocked.
2. **`~` targets are judged inside the repository.** `emit` passes `~/x.js` through unchanged, and the
   main loop then treats it as a relative path (`$PWD/~/x.js`), so a write to the home folder is blocked as
   if it were code here.
3. **A bare folder in `git checkout -- docs` is blocked.** The folder name is judged as a code file.

## Who is affected, and how badly
Item 1 is a narrow way past the guard. The git pre-commit hook and the PR check still catch the change.
Items 2 and 3 are wrong blocks; they cost a retry.

## How to reproduce
Feed each command to `.oomm/hooks/guard-bash.sh` on a branch with no work item: 1 exits 0, and 2 and 3
exit 2.

## Workaround
For 2, write the absolute home path. For 3, name the files rather than the folder.

## Cause (if known)
1. The pattern `[0-9]?>>?` has no `|` alternative.
2. Leading `~` is never expanded to `$HOME`.
3. Folders aren't told apart from files before `edit_allowed`.
