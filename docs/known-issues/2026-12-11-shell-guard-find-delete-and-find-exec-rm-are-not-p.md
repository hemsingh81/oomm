---
id: 2026-12-11-shell-guard-find-delete-and-find-exec-rm-are-not-p
title: Shell guard: find -delete and find -exec rm are not parsed
severity: medium          # critical | high | medium | low
status: fixed             # open | workaround | fixed | wont-fix
owner: Hem Singh <hemsingh81@gmail.com>
created: 2026-12-11
found_in: v1.2.8 (also main)
work_item: docs/work/2026-12-12-guard-runtime/
sources: template/.oomm/hooks/guard-bash.sh
---

# Known issue: Shell guard: find -delete and find -exec rm are not parsed

## What happens
`find … -delete` and `find … -exec rm …` aren't parsed, so `find src -name '*.js' -delete` is allowed while code is blocked, and `find docs/work/F-1 -name work.md -delete` at implement.

## Who is affected, and how badly
Anyone relying on the guard to stop file removal while code is blocked.

## How to reproduce
`find src -name '*.js' -delete` with no work item: allowed.

## Workaround
None in the guard.

## Cause (if known)
Judging `find`'s start folders as targets would refuse `find . -name '*.pyc' -delete` in every phase, so the owner chose to record it (Q6, docs/work/2026-12-10-guard-rest/).

## Fixed
In `docs/work/2026-12-12-guard-runtime/`: `find` is judged by the files it could match, not by its start folders: one `git ls-files` of the start folders, filtered by `-name`/`-iname`/`-type` in a plain AND chain. `-delete` writes them, `-exec`/`-execdir`/`-ok`/`-okdir` runs its command with `{}` standing for them, `-fprint*` and `-fls` write their file. `find . -name '*.pyc' -delete` stays allowed while code is blocked when only ignored files match.
