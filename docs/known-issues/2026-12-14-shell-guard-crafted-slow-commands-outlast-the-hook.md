---
id: 2026-12-14-shell-guard-crafted-slow-commands-outlast-the-hook
title: Shell guard: crafted slow commands outlast the hook timeout
severity: medium          # critical | high | medium | low
status: open              # open | workaround | fixed | wont-fix
owner: Hem Singh <hemsingh81@gmail.com>
created: 2026-12-14
found_in: v1.2.9 (review of docs/work/2026-12-12-guard-runtime, round 11 re-check)
work_item:                # docs/work/<id>/ once someone picks it up
sources: template/.oomm/hooks/guard-bash.sh
---

# Known issue: Shell guard: crafted slow commands outlast the hook timeout

## What happens
A hook that runs past its 30 s timeout doesn't block the command. Two crafted inputs make the shell guard that slow, so
a file write in the same command runs:
- a `#` comment holding a quote, followed by about 1,500 nested `$(`: the nesting check doesn't skip comments or heredoc
  bodies, so it doesn't refuse it (55.7 s; main 1.5 s);
- thousands of flat commands with no nesting, such as 3,000 `trap 'echo' INT` (51 KB, 45.6 s; main 3.2 s). 2,500
  `bash -c` take 23.1 s: still under the timeout, but the same trend.

## Who is affected, and how badly
Only commands written on purpose to beat the guard. Everyday commands take well under a second. The guard is a
guard-rail for AI assistants, not a security boundary; the git pre-commit hook and the pull request check still apply.

## How to reproduce
See review round 11 re-check in `docs/work/2026-12-12-guard-runtime/review.md` (class (b) items 1 and 2).

## Workaround
None needed for normal use.

## Cause (if known)
The nesting check (before PREP in `guard-bash.sh`) counts `(`, `{` and `$(` without knowing comments or heredoc bodies,
and the per-command passes grow faster than linearly (1,500 traps take 12.6 s, 3,000 take 45.6 s). Fix: skip comments in the nesting pass, and add a lower size
cap or a time budget that fails closed.
