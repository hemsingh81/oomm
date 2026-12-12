---
id: 2026-12-11-shell-guard-a-target-made-when-the-command-runs
title: Shell guard: a target made when the command runs
severity: medium          # critical | high | medium | low
status: fixed             # open | workaround | fixed | wont-fix
owner: Hem Singh <hemsingh81@gmail.com>
created: 2026-12-11
found_in: v1.2.8 (also main)
work_item: docs/work/2026-12-12-guard-runtime/
sources: template/.oomm/hooks/guard-bash.sh
---

# Known issue: Shell guard: a target made when the command runs

## What happens
A redirect target built when the command runs (`f=$(ls docs/work/F-1/w*); echo x >> $f`, `echo x >> $(printf docs/work/F-1/work.md)`) is judged as a file literally named `$f` or `$(…)`, which counts as code. While code may change (an item at implement) such a command can write a `work.md`.

## Who is affected, and how badly
Owners of work items at implement: a record can be changed by hand outside `oomm.sh`. While code is blocked these commands are blocked anyway.

## How to reproduce
At implement: `f=docs/work/F-1/work.md; echo x >> "$f"` (the variable quoted), so the hook allows it. (The unquoted `echo x >> $f` first recorded here was already blocked: the guard replaced plain variables set in the command.)

## Workaround
None in the guard. AGENTS.md forbids writing records by hand.

## Cause (if known)
The guard reads the command text and can't know a variable's or substitution's value. Refusing every expanded target would also block `> "$tmp"` and `> "$(mktemp)"`, so the owner chose to record it (Q6, docs/work/2026-12-10-guard-rest/).

## Fixed
In `docs/work/2026-12-12-guard-runtime/`: Values the guard can know are worked out (a plain variable set once in the command, quoted or not; `$TMPDIR`; `$PWD`, `$(pwd)`, `$(git rev-parse --show-toplevel)`; `$(mktemp)`; values without a `/`; `for` loops over plain words or globs). Any other name made when the command runs is judged by its last part: one that could be a `work.md` is refused in every phase, a folder that could hold work items too, and the rest counts as code. A name after an absolute folder outside the repository is taken to stay there (Q1 (a)). Residuals (Q1: a value holding `..` after such a folder; Q3: the output of file-listing commands is refused rather than read) are listed in the umbrella issue `2026-12-09-shell-guard-misses-and-misjudges-targets-and-bare-.md`.
