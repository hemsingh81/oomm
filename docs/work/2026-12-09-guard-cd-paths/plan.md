# Plan: Shell guard: a relative write after a cd is "could be any file"

Revision 2, 2026-12-09. Revision 1 tried to follow each `cd`. Four review rounds each found more ways a
`cd` might not move the shell the way the guard assumed: a `cd` in an `if`/`for`/`case` block, after `||`,
`&` or another command, in a pipe, a failing `cd`, `env`/`sudo cd`, extra operands, `\cd`, `CDPATH`, and
redirects on the `cd` itself. Every one was a new way past the guard. Hem chose to stop following `cd`.

## Root cause (proven)
`list_targets` in `template/.oomm/hooks/guard-bash.sh` prints each write target as written, and the main
loop resolves relative ones against the folder the command started in (`$PWD`). After a `cd` that is the
wrong folder. Reproduced: see `requirement.md`.

## Change
1. **Any `cd` means "could be any file".** Before listing targets, the guard checks whether the command
   has the word `cd`, `\cd`, `pushd` or `popd`, anywhere and in any form (with `env`, `sudo`, `command`,
   inside blocks, pipes or subshells). If it does, every relative target goes through `emit` as
   `__ANY__`. `__ANY__` is already used for names the guard can't read, and the existing
   `edit_allowed "__any_code_file__"` check decides it: blocked where code may not change, allowed where
   it may.
2. **Absolute targets** (`/tmp/out`, `/abs/path/src/a.js`) and `__ANY__` are judged as they are.
3. **`git checkout` and `git restore`** after a `cd`: a branch or commit name (`git rev-parse --verify`)
   and the name after `-b`/`-B`/`--orphan` are not files, so `cd "$R" && git checkout main` stays
   allowed. Other names are "could be any file".
4. **Kept from the review rounds, because they only make the guard stricter:**
   - Commands after `if`, `then`, `else`, `elif`, `do`, `while`, `until`, `{`, `!` or `time` are
     checked. Before, `for f in src/a.js; do rm $f; done` and `time cp a src/b.js` were let through.
   - Every target goes through the one `emit` function.
5. **Removed:** following the folder (`cwd` joins, `lead`, `unsure`, the `[ -d ]` check).
6. **The word check is deliberately broad.** `echo cd >> docs/x.md` also counts, and is blocked where
   code is blocked. That is rare and costs one retry. Quoted text with spaces is masked, so a commit
   message like `-m "cd fix"` doesn't count, but a one-word quoted `"cd"` does.
7. **No exceptions.** A `cd` to the folder the command already runs in (`cd /path/of/repo && …`) counts
   too. An exception for it was tried in review round 7, and round 8 showed it could be bypassed (an
   escaped space or `;` after the path, or a variable reassigned before the `cd`), so Hem chose to drop it.
8. **Message.** A relative path after a `cd` is blocked with its own reason ("a relative path after a cd
   … Write it as an absolute path"), not the generic "this command can change code".
9. **Not covered** (recorded in the open guard known issue): a `cd` inside `eval`, a backtick or a shell
   function, or built by expansion (`$x"d"`, `$(printf c)d`, `${1}d`).

## Tests (`tests/e2e.sh`; the fixture has no work item, so code is blocked)
- **Still blocked:** `cd docs && echo x > ../src/a.js`, `cd docs && sed -i … ../src/a.js`,
  `cd src && git checkout -- a.js` and `git restore a.js`, `env cd docs; echo x > a.js`,
  `\cd src; echo x > ../a.js`, `CDPATH=src cd docs; echo x > a.js`, `cd docs extra; echo x > notes.md`,
  `cd docs > src/a.js`, `if/for/{}` forms, and `for f in src/a.js; do rm $f; done`, `time cp a src/b.js`.
- **Now blocked, as on main:** `cd docs && echo x > notes.md`, `cd /tmp && echo x > a.js`,
  `pushd docs >/dev/null && echo x > notes.md`.
- **Blocked, round 8 attacks:** `cd $R\ /../repo/docs && … > ../src/a.js`, the same with `\;`, and
  `X=$R; X+=/docs; cd $X` / `X=${X}/docs` before `> ../src/a.js`. `cd $R && echo x > docs/n.md` is blocked
  too, and the message asks for the absolute path.
- **Allowed:** `cd docs && echo x > /tmp/out` (absolute), `cd $R && echo x > $R/docs/n.md`, `cd $X && git checkout main`,
  `cd $X && git checkout -b feat`. All the existing guard cases without a `cd` are unchanged.
- **The difference from main, run over every review probe (`probe*.sh`):** no command main blocks
  is allowed.

## Risks and rollout
- **More blocks after a `cd`** while code may not change: relative writes to `docs/` or to git-ignored
  files after a `cd` (including `cd /path/of/repo && …`) were allowed on main and are now blocked. The
  message says to use an absolute path, which avoids it.
- Ships in the next release; projects get it with `oomm.sh upgrade`. Rollback: revert the commit.

## Security
This closes the way past the guard (a relative path after `cd`) without adding any new reasoning about
folders, so the review rounds' bypass classes can't come back. The git pre-commit hook and the PR check
are unchanged.

## Knowledge base impact
| Page | Change |
|------|--------|
| `docs/known-issues/2026-12-09-shell-guard-resolves-relative-paths-without-the-co.md` | `status: fixed`, link this item, describe the chosen rule |
| `docs/known-issues/2026-12-09-shell-guard-misses-and-misjudges-targets-and-bare-.md` | title without `>/`; add `git checkout -- .` at the root and a redirect written before the command |
| `docs/architecture/flows/edit-guard-and-pr-check.md` | row 4: a `cd` makes relative targets "any file" |
| `docs/architecture/data-model.md` | line reference |
| `CHANGELOG.md` | Unreleased: Fixed entry rewritten |
| `docs/quality/test-strategy.md` | e2e count from this item's QA |

Separately (not this item): the `related` speed test fails now and then on main too, with
`fatal: could not parse HEAD` in its setup (main failed 2 of 6 runs, back to back with this branch).
Log it as a known issue.
