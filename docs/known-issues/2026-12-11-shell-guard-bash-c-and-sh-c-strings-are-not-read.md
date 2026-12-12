---
id: 2026-12-11-shell-guard-bash-c-and-sh-c-strings-are-not-read
title: Shell guard: bash -c and sh -c strings are not read
severity: medium          # critical | high | medium | low
status: fixed             # open | workaround | fixed | wont-fix
owner: Hem Singh <hemsingh81@gmail.com>
created: 2026-12-11
found_in: v1.2.8 (also main)
work_item: docs/work/2026-12-12-guard-runtime/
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

## Fixed
In `docs/work/2026-12-12-guard-runtime/`: The command string of `bash`/`sh`/`zsh`/`dash`/`ksh -c` (after wrappers, `xargs` or `find -exec`) and of `env -S`, and a heredoc fed to a shell with no script operand (`bash <<EOF`), are read as commands. A string the guard can't read (`bash -c "$CMD"`, `$'…'` with escapes, a substitution, more than three nested shells) is refused in every phase, like `eval`. A pipe into a shell (`… | sh`) and a script file (`bash x.sh`, `bash -s < x.sh`) stay programs, as before (Q5 (a)); that residual is listed in the umbrella issue `2026-12-09-shell-guard-misses-and-misjudges-targets-and-bare-.md`.
