---
id: engine-small-slips
title: Small engine slips seen while dogfooding
type: tech-debt
priority: low
status: done
owner: Hem Singh
created: 2026-12-08
work_item: docs/work/2026-12-08-dogfooding-fixes/
sources: template/.oomm/oomm.sh, template/.oomm/lib.sh
---

# Improvement: Small engine slips seen while dogfooding

## Problem or opportunity
- `oomm.sh new` leaves the work.md heading as `# <title>`; the title is only in the front matter.
- A note like "Merged in #17" is logged as "Merged in 17" (the `#` is stripped).

## Proposal
Fill the heading in `new`; keep `#` in notes (only `|` needs escaping in a table row).

## Value and cost
Tiny; tidier records.
