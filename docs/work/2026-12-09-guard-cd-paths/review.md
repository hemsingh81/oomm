# Review: Shell guard and cd

Reviewer: `reviewer` subagent (independent; each round started fresh, given only the work item and
`main`), on 2026-12-09. Thirteen rounds.

**Final verdict:** approve (round 13). The plan's history: revision 1 (follow each `cd`) went through
rounds 1–4. Each round found new ways past the guard, so Hem chose revision 2 ("never follow cd"), which
rounds 5–13 cover.

## Rounds on revision 1 (follow the cd)
| Round | Main findings | Resolution |
|-------|---------------|------------|
| 1 | Tests that passed on the old code too; `git checkout`/`restore` didn't follow `cd`; a `cd` in `if`/`for`/`{ }` was missed; a failing, `\|\|` or piped `cd` was followed | Fixed, then superseded by revision 2 |
| 2 | A `cd` after `&&` another command, in the background, after a pipe or in a `case` was followed (new bypasses); `git checkout main` blocked after an unknown `cd`; a table cell | Fixed, then superseded |
| 3 | A redirect on the `cd` itself was judged in the new folder (it truncated a code file) | Fixed, then superseded |
| 4 | `env`/`sudo cd`, extra operands, `\cd`, `CDPATH` | Led to revision 2 |

## Round 5 (revision 2)
| # | Severity | Finding | Resolution |
|---|----------|---------|------------|
| 1 | blocking | `~+`/`~-` paths after a `cd` passed through unchanged (`cd docs/sub && echo x > ~+/../../src/a.js` allowed) | Fixed: `~` paths are relative targets too; e2e cases for `>` and `cp` |
| 2 | should-fix | `c\d`, `cd''` and `cd""` weren't recognised as `cd` | Fixed: the check reads a copy without backslashes or empty quote pairs; 3 e2e cases. A `cd` in `eval`, a backtick or a function is recorded in the open known issue as out of reach |
| 3 | should-fix | Nothing tested that a write after a `cd` is allowed once code may change | Added next to "bash guard open" |
| 4 | nit | Duplicate `/tmp/out` case that couldn't show absolute paths are judged as written | Replaced with `$R/docs/n.md` (0) and `$R/src/a.js` (2) |
| 5 | nit | `cwd` name left over from revision 1 | Renamed `after_cd` (true/false) |
| 6 | nit | `test-strategy.md` cites `qa.md`, which QA writes | QA records the count; checked at release |
| 7 | nit | `drift` flags `docs/architecture/overview.md` | No change: it only names `guard-bash` in its diagram, which is still true |

## Round 6 (revision 2): approve
| # | Severity | Finding | Resolution |
|---|----------|---------|------------|
| 1 | should-fix | More spellings bash runs as `cd` were missed: `cd${IFS}x`, `pushd${IFS}x`, `{cd,x}`, `${x:-cd}`, `cd>/dev/null`, a backslash-newline inside the word | Fixed: the check joins continuation lines and matches the word next to anything that isn't part of a name; 6 e2e cases plus one showing `my-cd-notes.md` doesn't count |
| 2 | should-fix | The open guard known issue called `~` targets only wrong blocks, but `~/..` is normalised away and can reach code | Known issue rewritten: item 2 is also a way past the guard (already on main; out of scope here) |
| 3 | nit | CHANGELOG listed only some keywords | Reworded |
| 4 | nit | Handoff said e2e 244 | Updated |
| 5 | nit | `git checkout -- -b` dropped the target | After `--`, `-b`/`-B`/`--orphan` are emitted as names |

## Round 7 (revision 2): approve
| # | Severity | Finding | Resolution |
|---|----------|---------|------------|
| 1 | should-fix | `cd /path/of/repo && echo x > docs/n.md` (a common assistant command) and relative writes to git-ignored files after a `cd` were now blocked, with a message that contradicted itself ("docs can be edited") | A `cd`/`pushd` to the folder the command already runs in doesn't count (it can't move the shell); post-`cd` blocks get their own message asking for an absolute path; plan item 7–8, *Risks* and the CHANGELOG say so; 6 e2e cases |
| 2 | should-fix | A `cd` built by expansion (`$x"d"`, `$(printf c)d`, `${1}d`) is missed (already on main) | Recorded in the open guard known issue, item 5; plan item 9 |
| 3 | nit | Plan said quoted text is masked; a one-word quoted `"cd"` isn't | Plan item 6 reworded |
| 4 | nit | "No command main blocks is allowed" was too strong | Evidence below names the one intended difference |

## Round 8 (revision 2): changes required
| # | Severity | Finding | Resolution |
|---|----------|---------|------------|
| 1 | blocking | The round 7 exception (a `cd` to the folder the command runs in doesn't count) was matched after backslashes were dropped: `cd $R\ /../repo/docs` and `cd $R\;/…` moved the shell into `docs` while the guard saw `cd $R` | Hem chose to drop the exception; the attacks are e2e cases (2) |
| 2 | blocking | The exception trusted substituted variables: `X=$R; X+=/docs; cd $X`, `X=${X}/docs`, `X=$R/docs` | Same: exception dropped; e2e cases |
| 3 | should-fix | No tests for the exception's edge cases; probes compared only against main | Attack cases added; probes now also compared against the round 6 guard |
| 4 | should-fix (process) | Plan items 7–9 were added after the plan approval; item 7 loosened the approved rule | Plan reopened and approved again (see `log.md`) |
| 5 | nit | Long comment and CHANGELOG lines | Rewrapped |

## Round 9 (revision 2): changes required
| # | Severity | Finding | Resolution |
|---|----------|---------|------------|
| 1 | blocking | After a `cd`, a relative `work.md` target became "any file" and skipped the `work.md` refusal, so `cd $R && sed -i … docs/work/F-1/work.md` was allowed while code may change | A `work.md` target after a `cd` gets its own marker and is refused in every phase; 2 e2e cases at implement |
| 2 | should-fix | After a `cd`, `git restore <name>` and `git checkout HEAD <name>` skipped any operand that is also a ref name | Only `checkout`'s first operand may be a ref, and only if no file or folder of that name exists; `restore` skips `-s`/`--source` values and treats the rest as files; 4 e2e cases |
| 3 | nit | `%cd` (git's date format) counted as a `cd` | `%` before `cd` no longer counts; e2e case |
| 4 | nit | ANSI-C quoting (`$'\x63d'`) hides a `cd` (already on main) | Added to the open guard known issue, item 5 |

## Round 10 (revision 2): approve
| # | Severity | Finding | Resolution |
|---|----------|---------|------------|
| 1 | should-fix | `*work.md` also matched `network.md`, `homework.md` after a cd | Pattern is `work.md \| */work.md`; e2e case |
| 2 | should-fix | Plan item 3 describes the pre-round-9 ref skip; round 9 made it stricter and added the `work.md` refusal after a cd | Recorded in *Context and decisions* of `work.md`; raised with Hem at the release approval |
| 3 | nit | New blocks not in the CHANGELOG (name that is also a file or folder; branch only in another repository) | CHANGELOG reworded |
| 4 | nit | Evidence missed `git checkout -s x` / `git restore -s x` (newly allowed; neither writes a file) | Evidence below |
| 5 | nit | e2e left branches `src` and `docs` in the shared fixture | Deleted after use |
| – | outside | `cp`/`mv` into a work item folder and `git checkout -- docs/work/<id>` can replace `work.md` (on main too) | Added to the open guard known issue |

## Round 11 (revision 2): approve
| # | Severity | Finding | Resolution |
|---|----------|---------|------------|
| 1 | should-fix | Known issue item 6 said "while code may change"; it works in every phase, and the page's summary lines were stale | Reworded; items 6 and 7 listed as ways past the guard; reproduce section covers all items |
| 2 | nit | The `work.md`-after-a-cd message gave no way out for a non-item `work.md` | Message adds "write it as an absolute path" |
| 3 | nit | No e2e case for a bare `work.md` after a cd | `cd docs/work/F-1 && echo x >> work.md` → 2 |
| 4 | nit | The Context row called the change "stricter only", but the `-s`/`--source` value skip is looser (writes no file) | Row amended |
| 5 | nit | Long CHANGELOG line | Rewrapped |
| – | outside | `WORK.md` and `work.m*` reach `work.md` on macOS (on main too) | Known issue item 7 |

## Round 12: approve
Checked the round 11 delta (message, bare `work.md` test, known issue items 6–7, Context row): correct.
Two formatting nits (a short CHANGELOG line, a 170-character known-issue line) were reflowed; docs only.

## Round 13 (CI fix): approve
Ubuntu CI failed because the e2e repository lives under `/tmp` and the guard skipped `/tmp/…` targets
before the "inside the repository" check. The early skip was removed.
| # | Severity | Finding | Resolution |
|---|----------|---------|------------|
| 1 | should-fix | A symlinked spelling of the repository path is judged as outside it (on main too) | Known issue item 8; CHANGELOG line qualified |
| 2 | nit | The `/tmp` test repository isn't removed if the suite is interrupted, and nests in the fixture if `mktemp` fails | Not fixed: clean-up is already guarded; a test change would reopen review |
| 3 | nit | The fixed known issue cites an old line number | Not fixed: it describes v1.2.8 |
The removal also closes `echo x > /tmp/..<repo>/src/a.js`, which main allowed.

## Evidence
- e2e 277/0 on `/bin/bash` 3.2 (the only bash on this machine; earlier "bash 5" notes in this file were wrong: both runs used 3.2). Bash 5 runs in CI on the pull request (ubuntu).
- Every probe from the review rounds (225 commands: `probe*.sh`, `rv*.sh`, `r7*.sh`, `r8*.sh`; round 9's `rv9*.sh` use an item at implement and branches named like folders), run with main's guard and this
  branch's: the only commands main blocks that are now allowed are `git checkout -B src/a.js`,
  `git checkout -s src/a.js` and `git restore -s src/a.js`; none of them writes a file.
- The only commands both main and this branch still allow are already recorded in the open guard known
  issue: `>|`, `~/..`, and a `cd` inside `eval`.
- Against the round 6 guard, the only command now allowed that it blocked is `git log --format=%cd > docs/x.md`, which has no `cd`.
