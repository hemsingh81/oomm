---
id: 2026-12-11-shell-guard-git-stash-push-is-not-checked
title: Shell guard: git stash (push) is not checked
severity: low          # critical | high | medium | low
status: open              # open | workaround | fixed | wont-fix
owner: Hem Singh <hemsingh81@gmail.com>
created: 2026-12-11
found_in: v1.2.8 (also main)
work_item:                # docs/work/<id>/ once someone picks it up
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
