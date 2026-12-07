---
id: engine-flags-as-notes
title: Engine commands take an unknown --flag as the note
type: tech-debt
priority: medium
status: proposed
owner: Hem Singh
created: 2026-12-07
work_item:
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
