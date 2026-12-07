---
id: template-skills-shadowing
title: Skills listed twice when working on the Oomm repository
type: ux
priority: low
status: proposed
owner: Hem Singh
created: 2026-12-08
work_item: docs/work/2026-12-07-related-context/
sources: template/.claude/skills/
---

# Improvement: Skills listed twice when working on the Oomm repository

## Problem or opportunity
Claude Code treats `template/.claude/skills/` as directory-scoped skills, so here every Oomm skill is
listed twice (root and `template:` variants), which costs context and can confuse which one to follow.
Only affects this repository, not installed projects.

## Proposal
Check whether Claude Code settings can exclude a folder from skill discovery; otherwise note in
CONTRIBUTING that the root (unscoped) skills are the ones that govern work here.

## Value and cost
Small; saves context on every session in this repository.
