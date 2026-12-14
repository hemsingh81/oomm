---
id: 2026-12-12-shell-guard-read-the-output-of-file-listing-comman
title: Shell guard: read the output of file-listing commands
type: ux                  # tech-debt | idea | performance | security | ux | process
priority: low             # high | medium | low
status: proposed          # proposed | accepted | in-progress | done | rejected
owner: Hem Singh <hemsingh81@gmail.com>
created: 2026-12-12
work_item:
sources: template/.oomm/hooks/guard-bash.sh
---

# Improvement: Shell guard: read the output of file-listing commands

## Problem or opportunity
Since `docs/work/2026-12-12-guard-runtime/`, a file name made when the command runs is judged by its last
part. The output of a file-listing command is such a name, so `sed -i '' s/a/b/ $(grep -rl old src)` and
`git ls-files '*.js' | xargs sed -i ''` are refused in every phase: their last part could be a `work.md`
(Q3 (a) there). The message points to a glob or `find … -exec`, which the guard judges by what they match,
so the retry is one command, but it is still a wrong block of an everyday command.

## Proposal
Read `grep -l`/`-r`, `rg -l`, `git ls-files`, `git diff --name-only`, `find` and `ls` output as "files under
the folders they name" (and, for `git ls-files`/`find`, filtered by their patterns) and judge those folders,
as `find` is judged now (Q3 (b) of `docs/work/2026-12-12-guard-runtime/plan.md`).

## Value and cost
Fewer wrong blocks for common refactoring commands. A small parser per tool and one `git ls-files` per
command; measure how often the refusal is hit after release before taking it on.
