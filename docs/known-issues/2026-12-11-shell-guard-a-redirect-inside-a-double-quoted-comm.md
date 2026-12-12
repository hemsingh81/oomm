---
id: 2026-12-11-shell-guard-a-redirect-inside-a-double-quoted-comm
title: Shell guard: a redirect inside a double-quoted command substitution is not read
severity: medium          # critical | high | medium | low
status: fixed             # open | workaround | fixed | wont-fix
owner: Hem Singh <hemsingh81@gmail.com>
created: 2026-12-11
found_in: v1.2.8 (also main)
work_item: docs/work/2026-12-12-guard-runtime/
sources: template/.oomm/hooks/guard-bash.sh
---

# Known issue: Shell guard: a redirect inside a double-quoted command substitution is not read

## What happens
A redirect inside a command substitution in double quotes isn't read: `echo "$(echo x > src/a.js)"` is
allowed while code is blocked, and `echo "$(echo x >> docs/work/F-1/work.md)"` can append to a `work.md` in
any phase. Command words there are read (so an `eval` inside is still refused), but write targets are not.

## Who is affected, and how badly
Anyone relying on the guard: a narrow, deliberate spelling gets a write past it.

## How to reproduce
With no work item: `echo "$(echo x > src/a.js)"` exits 0 from `guard-bash.sh`.

## Workaround
None in the guard. AGENTS.md forbids working around it.

## Cause (if known)
Quoted text is replaced by `_Q_` before the write targets are parsed, so a `$(…)` inside double quotes is
hidden from the target parser. Found during review round 3 of `docs/work/2026-12-10-guard-rest/`.

## Fixed
In `docs/work/2026-12-12-guard-runtime/`: Command substitutions (`$( )`, backticks, `<( )`, `>( )`), quoted or not, are lifted out of their word and read as commands of their own, so a redirect inside `"$(…)"` is judged (`echo "$(echo x > src/a.js)"` is blocked while code is, and a `work.md` target is refused in every phase).
