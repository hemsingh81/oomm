---
id: 2026-12-11-shell-guard-inside-arithmetic-is-read-as-a-heredoc
title: Shell guard: << inside arithmetic is read as a heredoc and hides the next lines
severity: medium          # critical | high | medium | low
status: fixed             # open | workaround | fixed | wont-fix
owner: Hem Singh <hemsingh81@gmail.com>
created: 2026-12-11
found_in: v1.2.8 (also main)
work_item: docs/work/2026-12-12-guard-runtime/
sources: template/.oomm/hooks/guard-bash.sh
---

# Known issue: Shell guard: << inside arithmetic is read as a heredoc and hides the next lines

## What happens
`<<word` inside arithmetic (`$((1<<x))`, `(( a << b ))`) is read as the start of a heredoc, so the guard skips
the lines after it up to one reading `word`. Bash treats `<<` there as a shift and runs those lines, so a
write on them is never judged: a multi-line command `echo $((1<<x))`, `echo y >> docs/work/F-1/work.md`, `x`
is allowed at implement.

## Who is affected, and how badly
Anyone relying on the guard: a deliberate multi-line spelling gets a write past it.

## How to reproduce
At implement, feed the three lines above as one command to `guard-bash.sh`: it exits 0.

## Workaround
None in the guard. AGENTS.md forbids working around it.

## Cause (if known)
The heredoc-dropping awk at the top of `template/.oomm/hooks/guard-bash.sh` matches `<<-?word` without excluding
arithmetic. Fix: skip `<<` inside `$((…))` or a `((…))` command, using the same `arith_at` test. Found during
review round 4 of `docs/work/2026-12-10-guard-rest/`.

## Fixed
In `docs/work/2026-12-12-guard-runtime/`: The heredoc pass now walks the command once, tracking quotes, comments, `$( )`, backticks and arithmetic: `<<` starts a heredoc only outside them, and not as part of `<<<`. The quoted (`echo "a<<b"`), here-string (`cat <<<x`) and comment (`# <<x`) forms that hid the next lines the same way are fixed too (Q6 (a)).
