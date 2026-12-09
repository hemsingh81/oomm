---
id: 2026-12-09-project-records-disagree-with-practice
title: Project records disagree with practice
type: process
priority: low
status: proposed          # proposed | accepted | in-progress | done | rejected
owner: Hem Singh <hemsingh81@gmail.com>
created: 2026-12-09
work_item:
sources: .oomm/config.json, CONTRIBUTING.md, tests/run-all.sh
---

# Improvement: Project records disagree with practice

## Problem or opportunity
This repository's settings and contributor guide disagree with what is actually done:
1. **Commit messages.** `.oomm/config.json` says Conventional Commits, but history uses
   `<item title>: <change>`.
2. **Branch names.** Tech items are configured as `chore/<id>`, but `tech/2026-12-09-upgrade-root-oomm`
   was used.
3. **Coverage.** `coverage_min: 80` is set, but there's no coverage command, so nothing measures it.
4. **Suite list.** `CONTRIBUTING.md` lists the suites `run-all.sh` runs but leaves out `related`
   (`tests/run-all.sh:8` runs it).
5. **Changelog timing.** The config says the changelog is updated in each PR; `CONTRIBUTING.md` says
   the section is added at release.

## Proposal
Decide each one (tech-lead), then change the config with `oomm-init` or fix `CONTRIBUTING.md` to
match. `docs/engineering/standards.md` marks items 1 and 3 "Unknown — ask tech-lead" until then.

## Value and cost
AI assistants follow the config, so wrong settings lead to wrong commits and branch names. About half
an hour of decisions and edits.
