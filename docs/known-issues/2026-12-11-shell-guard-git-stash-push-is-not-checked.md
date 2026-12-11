---
id: 2026-12-11-shell-guard-git-stash-push-is-not-checked
title: Shell guard: git stash (push) is not checked
severity: low          # critical | high | medium | low
status: fixed             # open | workaround | fixed | wont-fix
owner: Hem Singh <hemsingh81@gmail.com>
created: 2026-12-11
found_in: v1.2.8 (also main)
work_item: docs/work/2026-12-12-guard-runtime/
sources: template/.oomm/hooks/guard-bash.sh
---

# Known issue: Shell guard: git stash (push) is not checked

## What happens
`git stash` (push) reverts uncommitted changes in the working tree, an `oomm.sh` record included, like `git checkout -- .`; `git stash -u` also removes untracked files, such as a new item's folder. The guard doesn't judge it.

## Who is affected, and how badly
Low: the changes are kept in the stash and come back with `git stash pop` (which the guard judges).

## How to reproduce
`git stash` with an uncommitted change to a `work.md`: allowed.

## Workaround
`git stash pop`.

## Cause (if known)
Recorded rather than fixed (Q6, docs/work/2026-12-10-guard-rest/): the change is recoverable from the stash.

## Fixed
In `docs/work/2026-12-12-guard-runtime/`: `git stash` (push, save, or bare) is judged by the files it rewrites: those that differ from `HEAD`, plus the untracked (and with `-a` ignored) ones with `-u`/`-a`, within its pathspecs. A pathspec the guard can't read, or a `cd`, means the whole repository. A stash that would rewrite code while code is blocked is blocked, like `git checkout -- <files>` (Q9 (a)).
