---
id: 2026-12-11-shell-guard-bash-c-and-sh-c-strings-are-not-read
title: Shell guard: bash -c and sh -c strings are not read
severity: medium          # critical | high | medium | low
status: open              # open | workaround | fixed | wont-fix
owner: Hem Singh <hemsingh81@gmail.com>
created: 2026-12-11
found_in: v1.2.8 (also main)
work_item:                # docs/work/<id>/ once someone picks it up
sources: template/.oomm/hooks/guard-bash.sh
---

# Known issue: Shell guard: bash -c and sh -c strings are not read

## What happens
`bash -c '…'` and `sh -c "…"` pass their command as quoted text, which the guard doesn't read, so `bash -c 'echo x > src/a.js'` is allowed while code is blocked, and `bash -c 'echo x >> docs/work/F-1/work.md'` at implement.

## Who is affected, and how badly
Anyone relying on the guard: it can be bypassed by wrapping a command in an interpreter, like any program or script.

## How to reproduce
`bash -c 'echo x > src/a.js'` with no work item: allowed.

## Workaround
None in the guard. AGENTS.md forbids working around it.

## Cause (if known)
Interpreters aren't parsed by design. Reading `-c` strings as commands is possible and would be a follow-up (Q6, docs/work/2026-12-10-guard-rest/).
