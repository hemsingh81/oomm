---
id: 2026-12-14-shell-guard-strict-rules-refuse-counters-exported-
title: Shell guard: strict rules refuse counters, exported values in child shells and mixed quoted strings
severity: low
status: open              # open | workaround | fixed | wont-fix
owner: Hem Singh <hemsingh81@gmail.com>
created: 2026-12-14
found_in: v1.2.9 (review of docs/work/2026-12-12-guard-runtime, round 11 re-check)
work_item:                # docs/work/<id>/ once someone picks it up
sources: template/.oomm/hooks/guard-bash.sh
---

# Known issue: Shell guard: strict rules refuse counters, exported values in child shells and mixed quoted strings

## What happens
The shell guard's strict rules from docs/work/2026-12-12-guard-runtime refuse some safe commands, in every phase:
- **Arithmetic counters:** any assigning arithmetic makes every variable unknown, so
  `n=0; for …; do ((n++)); done; echo x > "$out"` is refused.
- **Exported values in a child shell:** `export OUT=docs/n.md; bash -c 'echo x > "$OUT"'` is refused, because no value is
  carried into a child shell's string.
- **Mixed double-quoted strings:** one `\$` in a double-quoted `-c` string makes every variable in it unknown, including
  a parent `$f` the parent shell fills in.

## Who is affected, and how badly
Commands that write to a variable's path after these forms. The refusal message says what to do: write the path
literally, or split the command.

## How to reproduce
See review round 11 re-check in `docs/work/2026-12-12-guard-runtime/review.md` (class (b) items 3 to 5).

## Workaround
Write the target path literally, or run the counting or the child shell as a separate command.

## Cause (if known)
Chosen on purpose (Hem, 2026-12-13: strictest simple rule). Better rules: mark only the names arithmetic assigns (NOK for
`$x` or subscript names); carry exported values into child strings; mark only the escaped variables as child-expanded.
