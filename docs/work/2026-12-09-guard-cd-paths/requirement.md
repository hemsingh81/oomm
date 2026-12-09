# Requirement: Shell guard ignores cd when resolving the files a command writes

Known issue: `docs/known-issues/2026-12-09-shell-guard-resolves-relative-paths-without-the-co.md`.

## The bug
`template/.oomm/hooks/guard-bash.sh` lists the files a shell command writes (`list_targets`) and resolves
each relative one against the hook's own folder (`abs="$PWD/$t"`, line 118). A `cd` earlier in the
same command is ignored, so the guard judges the wrong file:
- **Wrongly allowed (the security part).** From the repository root, `cd docs && printf x > ../src.txt`
  is judged as `<root>/../src.txt`, which is outside the repository, so it's let through. The file
  actually written is `<root>/src.txt`, a code file, on a branch that may not write code.
- **Wrongly blocked.** `cd /other/repo && … > AGENTS.md.new` was refused as if the file were in this
  repository, and so was `cd docs/architecture && sed -i … overview.md`, even though `docs/` is always
  editable. Both happened on 2026-12-09.

## Reproduce
In `tests/e2e.sh`'s fixture (no work item, so code is blocked):
- `gbash 'cd docs && echo x > ../src/a.js'` exits 0. It should exit 2.
- `gbash 'cd /tmp && echo x > a.js'` exits 2. It should exit 0.
- `gbash 'cd docs && echo x > notes.md'` exits 2 (judged as `notes.md` at the root, which is code). It
  should exit 0.

Confirmed on 2026-12-09 against this repository (item at plan, so code is blocked): the three
commands above gave 0, 2 and 2. `echo x > src.txt` alone gives 2, as it should.

## Expected
A relative write target is resolved against the folder the command has `cd`'d to by that point.
Where the guard can't tell the folder (a `cd` to a variable, a substitution or `-`, or a `cd` inside a
subshell), it treats a relative target as "could be any file". That is what it already does for file
names it can't read: blocked where code may not change, allowed where it may.

## Out of scope
Other ways of changing folder: `git -C`, `make -C`, `npm --prefix`, `env -C`. They're less common, and
tools that change folder internally write to files the guard can't see anyway (its header says it's a
guard rail, not a sandbox). The git pre-commit hook and the PR check still see the real paths.
