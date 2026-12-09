# Plan: Shell guard follows cd when resolving write targets

## Root cause (proven)
`list_targets` in `template/.oomm/hooks/guard-bash.sh` splits the command into parts at `; & | ( )` and
prints each part's write targets as written. The main loop then resolves relative targets against
`$PWD`, the folder the command started in (line 118). Nothing records a `cd`, so after one, every
relative target is judged in the wrong folder. Reproduced: see `requirement.md`.

## Change
All in `list_targets`, which already reads the parts in order inside one subshell, so it can carry
state:
1. **Track the folder.** Keep `cwd`: empty means where the command started; `?` means a folder the guard
   can't tell. On a `cd` or `pushd` part:
   - `cd dir`: relative names join the current `cwd`; absolute ones replace it.
   - `cd`, `cd ~` and `cd ~/x` use `$HOME`.
   - `cd -`, a target holding `$`, a backtick or a quoted name (`_Q_`), and `popd` set `?`.
   - Leading options (`-P`, `-L`) are skipped.
2. **Subshells.** Parts are split at `(`, so the guard can't see where a subshell ends. If the command
   contains `(` (a subshell or `$(…)`), any `cd` sets `?` instead of a folder. That is conservative: a
   `cd` in `(cd x && …)` no longer changes how the rest of the command is judged.
3. **Resolve on output.** Every target goes through one `emit` function:
   - `__ANY__`, absolute paths and `~` paths are printed as they are;
   - with `cwd` empty, the target is printed as it is (today's behaviour);
   - with `cwd` set to a folder, `cwd/target` is printed;
   - with `cwd` set to `?`, `__ANY__` is printed, meaning "could be any file". The existing
     `edit_allowed "__any_code_file__"` check then decides.

   This covers redirections, `sed -i`/`perl -i`, `tee`/`touch`/`truncate`/`rm`, `cp`/`mv`/`install`/`ln`
   and `git checkout|restore`.
4. **Nothing else changes.** The main loop already turns `cwd/target` into an absolute path, normalises
   `..` (`normpath`) and skips paths outside the repository and temporary paths. So `cd /tmp && … > a.js`
   becomes `/tmp/a.js` and is allowed, and `cd docs && … > ../src.txt` becomes `<root>/src.txt` and is
   judged as code.

## Tests (`tests/e2e.sh`, next to the other `bash:` guard cases; no work item there, so code is blocked)
- `cd docs && echo x > ../src/a.js` → 2 (today 0, the bug)
- `cd docs && echo x > notes.md` → 0 (today 2)
- `cd /tmp && echo x > a.js` → 0 (today 2)
- `cd src && sed -i '' s/a/b/ a.js` → 2
- `cd docs; cd ../src; echo x > a.js` → 2 (a chain of cds)
- `cd $X && echo x > a.md` → 2 (unknown folder means any file)
- `(cd docs && echo x > a.md); echo y > b.md` → 2 (subshell, conservative)
- `cd docs && echo x > /tmp/out` → 0 (absolute target unaffected)
- the existing cases unchanged.

## Risks and rollout
- **More blocks** where a `cd` can't be followed and code may not change. The message is the usual
  one, and using an absolute path avoids it.
- **Rollout:** ships in the next release; projects get it with `oomm.sh upgrade`. The root copy is
  updated by the usual upgrade. Rollback: revert the commit.

## Security
This closes a way past the guard (a relative path after `cd`). The guard stays a guard rail; the git
pre-commit hook and the PR check are unchanged and remain the real checks.

## Knowledge base impact
| Page | Change |
|------|--------|
| `docs/known-issues/2026-12-09-shell-guard-resolves-relative-paths-without-the-co.md` | `status: fixed`, link this item |
| `docs/architecture/flows/edit-guard-and-pr-check.md` | one line: the shell guard follows `cd` |
| `CHANGELOG.md` | Unreleased: Fixed entry |
