# Review: Shell guard and cd

Reviewer: `reviewer` subagent (independent; each round started fresh, given only the work item and
`main`), on 2026-12-09. Nine rounds.

**Final verdict:** round 9 below. The plan's history: revision 1 (follow each `cd`) went through
rounds 1–4. Each round found new ways past the guard, so Hem chose revision 2 ("never follow cd"), which
rounds 5–9 cover.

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

## Round 9
Final check after the exception was dropped; see the end of this file.

## Evidence
- e2e 265/0 on bash 5 and `/bin/bash` 3.2.
- Every probe from the review rounds (179 commands: `probe*.sh`, `rv*.sh`, `r7*.sh`), run with main's guard and this
  branch's: the only command main blocks that is now allowed is `git checkout -B src/a.js`, which
  creates a branch and writes no file.
- The only commands both main and this branch still allow are already recorded in the open guard known
  issue: `>|`, `~/..`, and a `cd` inside `eval`.
