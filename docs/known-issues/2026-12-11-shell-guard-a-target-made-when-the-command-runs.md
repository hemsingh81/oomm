---
id: 2026-12-11-shell-guard-a-target-made-when-the-command-runs
title: Shell guard: a target made when the command runs
severity: medium          # critical | high | medium | low
status: open              # open | workaround | fixed | wont-fix
owner: Hem Singh <hemsingh81@gmail.com>
created: 2026-12-11
found_in: v1.2.8 (also main)
work_item:                # docs/work/<id>/ once someone picks it up
sources: template/.oomm/hooks/guard-bash.sh
---

# Known issue: Shell guard: a target made when the command runs

## What happens
A redirect target built when the command runs (`f=$(ls docs/work/F-1/w*); echo x >> $f`, `echo x >> $(printf docs/work/F-1/work.md)`) is judged as a file literally named `$f` or `$(…)`, which counts as code. While code may change (an item at implement) such a command can write a `work.md`.

## Who is affected, and how badly
Owners of work items at implement: a record can be changed by hand outside `oomm.sh`. While code is blocked these commands are blocked anyway.

## How to reproduce
At implement: `f=docs/work/F-1/work.md; echo x >> $f`, so the hook allows it.

## Workaround
None in the guard. AGENTS.md forbids writing records by hand.

## Cause (if known)
The guard reads the command text and can't know a variable's or substitution's value. Refusing every expanded target would also block `> "$tmp"` and `> "$(mktemp)"`, so the owner chose to record it (Q6, docs/work/2026-12-10-guard-rest/).
