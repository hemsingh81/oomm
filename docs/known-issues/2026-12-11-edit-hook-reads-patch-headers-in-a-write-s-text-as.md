---
id: 2026-12-11-edit-hook-reads-patch-headers-in-a-write-s-text-as
title: Edit hook reads patch headers in a Write's text as targets
severity: low          # critical | high | medium | low
status: open              # open | workaround | fixed | wont-fix
owner: Hem Singh <hemsingh81@gmail.com>
created: 2026-12-11
found_in: v1.2.8 (also main)
work_item:                # docs/work/<id>/ once someone picks it up
sources: template/.oomm/hooks/run.sh
---

# Known issue: Edit hook reads patch headers in a Write's text as targets

## What happens
The edit hook (`template/.oomm/hooks/run.sh:87-92`, `edit_paths`) treats every `+++ b/<path>` line in a file tool's arguments as a target, a Write's `content` included. Writing a file whose text contains a patch header naming code or a `work.md` (a test, a doc showing a diff) is refused as if it wrote that path, even outside the repository.

## Who is affected, and how badly
Contributors writing tests or docs that contain patch text; it's a wrong block, not a hole.

## How to reproduce
While code is blocked, Write a scratch file whose content has a line `+++ b/src/a.js`: refused.

## Workaround
Build the patch text at run time (as `tests/e2e.sh` does), or split the `+++ b/` line.

## Cause (if known)
`edit_paths` reads patch headers so that a tool's patch-style input (`apply_patch`) is judged; it doesn't tell a patch input apart from file content (G7 in docs/work/2026-12-10-guard-rest/).
