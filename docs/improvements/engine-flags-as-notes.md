---
id: engine-flags-as-notes
title: Engine commands take an unknown --flag as the note
type: tech-debt
priority: medium
status: done
owner: Hem Singh
created: 2026-12-07
work_item: docs/work/2026-12-08-dogfooding-fixes/
sources: template/.oomm/oomm.sh
---

# Improvement: Engine commands take an unknown --flag as the note

## Problem or opportunity
Found while dogfooding: `oomm.sh advance <id> --help` advanced the item and wrote "--help." as the
log note. The log can't be corrected by hand (the hooks refuse it), so a typo becomes history.

## Proposal
In commands that take a free-text note (`advance`, `reset`, `waiting`, `approve --quote`, ...), refuse
an argument that starts with `--` and isn't a known option, and support `--help` on every command.

## Value and cost
Small change in `template/.oomm/oomm.sh` plus tests; prevents wrong permanent log rows.

## Outcome (2026-12-08, docs/work/2026-12-08-dogfooding-fixes/)
`advance`, `reset` and `wait` refuse a note or value that starts with `--`; `--help` after any command
(except `route`, which takes the person's words as they are) prints that command's usage and changes
nothing; an option given without its value (`advance X --to`) is refused instead of looping. Not done:
refusing unknown options on every other command, `approve --quote`-style named notes, and `new X bug --parent` (a missing title takes the option as the title; found in QA).
