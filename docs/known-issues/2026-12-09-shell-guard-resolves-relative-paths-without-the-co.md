---
id: 2026-12-09-shell-guard-resolves-relative-paths-without-the-co
title: Shell guard resolves relative paths without the command's earlier cd
severity: medium
status: fixed
owner: Hem Singh <hemsingh81@gmail.com>
created: 2026-12-09
found_in: v1.2.8
work_item: docs/work/2026-12-09-guard-cd-paths/
sources: template/.oomm/hooks/guard-bash.sh
---

# Known issue: Shell guard resolves relative paths without the command's earlier cd

## What happens
The shell guard works out which files a command writes to by resolving each relative path against the
hook's own working folder (`abs="$PWD/$t"`, `template/.oomm/hooks/guard-bash.sh:118`). It ignores any
`cd` earlier in the same command, so it can judge the wrong file:
- **Wrongly blocked.** `cd /some/other/repo && … > AGENTS.md.new` was refused as if `AGENTS.md.new`
  were in this repository. The same happened with `cd docs/architecture && sed -i … overview.md`: the
  file is in `docs/`, which is always editable. Both happened on 2026-12-09.
- **Wrongly allowed (possible).** `cd src && sed -i … docs/x.md` is judged as `docs/x.md` (always
  editable), but the file actually written is `src/docs/x.md`. This is narrow, but it is a way past the
  guard.

## Who is affected, and how badly
AI sessions that `cd` inside one command. Wrong blocks cost a retry. Wrong passes weaken enforcement,
but the git pre-commit hook and the PR check still see the real paths, so nothing reaches main
unchecked.

## How to reproduce
On a branch with no work item, from the repository root, run `cd docs && printf x > ../src.txt`. The
guard resolves `../src.txt` against the root, decides it's outside the repository and lets it through,
but the file actually written is `src.txt` at the root, a code file. The other way round: a command that
`cd`s into another repository and writes a relative file name is blocked as if the file were here.

## Workaround
Use absolute paths, or no `cd`, in commands that write files.

## Cause (if known)
The guard parses the command's write targets but keeps no track of `cd`. Possible fix: follow
`cd <dir>` segments joined by `&&` or `;` when resolving later targets, and treat a `cd` the guard
can't follow (one with variables or substitutions) as "any file" (`__ANY__`).

## Fix
Fixed by `docs/work/2026-12-09-guard-cd-paths/`. The guard doesn't try to follow a `cd`: once a command
contains `cd`, `pushd` or `popd`, every relative write target counts as "could be any file". The wrong
blocks described above stay, as before this fix, while code may not change; an absolute path avoids them.

