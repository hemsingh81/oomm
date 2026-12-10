# QA: Shell guard misses the clobber redirect, home and symlinked paths, and work items replaced through folders

**Verdict: pass** (independent `qa` subagent, 2026-12-10, HEAD 3715852, /bin/bash 3.2.57, macOS APFS).

## Method
Fixture repositories built from this branch's `template/` and from `origin/main`'s (`git archive`): code
blocked (another branch's item F-1, a deleted file, `docs/link -> ../src`), an item at implement, and a
test-tier item at implement. Each probe fed `{"tool_input":{...}}` to `guard-bash.sh` / `guard-edit.sh`.

## Acceptance criteria (requirement.md table)
| Row | Evidence | Main | Branch |
|-----|----------|------|--------|
| 1 `>\|`, `>!`, `>>\|`, `>>!`, `>&file` | into `src/a.js` (blocked) and into `work.md` (implement) | 0 | 2 |
| 1 kept | `ls >&2`, `2>&1`, `exec 3>&-`, `&> /tmp/q.txt` | 0 | 0 |
| 2 `~`, `$HOME` | writes in the home folder | 2 | 0 |
| 2 back into the repository | `~/../../$P/src/a.js`, `…/work.md` | 0 | 2 |
| 3 folder restore | `git checkout -- docs`, `git restore docs` | 2 | 0 |
| 4 repository and patterns | `git checkout -- .`, `git restore .`, `rm -rf $P`, `-- src/*.js`, `-- deleted.js` | 0 | 2 |
| 4 with an uncommitted `work.md` | `git checkout -- .` at implement, message says to commit first | – | 2 |
| 6 item folders | `cp`/`cp -t`/`cp -R x/`/`mv` into, `rm -rf`/`mv` of an item folder, `git checkout HEAD~1 -- docs/work/F-1` | 0 | 2 |
| 6 kept | `cp notes.md docs/work/I-1/`, `cp a.md docs/` | – | 0 |
| 7 `work.md` spellings | `WORK.md`, `work.m*`, `w*`, `{work,x}.md`, `docs/**/work.md`, after a `cd` | 0 | 2 |
| 8 real paths | via a `/tmp` symlink, upper-case path, `docs/link`, from `$L`, `CLAUDE_PROJECT_DIR=$L` | 0 | 2 |
| Edit guard | path via `$L`, `docs/link/a.js`, `WORK.md` approval | 0 | 2 |

140 probes, all as expected. Test-tier item: tests writable (`>`, `>|`, `git checkout -- tests`), code refused.

## Regressions
About 100 further commands compared with main: no defects. Common assistant commands (reads, `git status/diff/log/add/commit`,
`npm test > /tmp/…`, `mkdir`/`touch`/`mv`/`sed -i`/heredoc in docs, `rm -rf dist`, `git checkout main`/`-b`,
`git restore --staged docs`) stay allowed. Differences from main are the intended ones (plan's accepted new
blocks: folders holding work items, restores undoing an uncommitted `work.md`). Invalid input does not crash.
30 parallel pairs gave consistent results.

## Full suite (`bash tests/run-all.sh`)
```
e2e: PASS=391 FAIL=0
tools: PASS=120 FAIL=0
ci: PASS=106 FAIL=0
install: PASS=62 FAIL=0
init: PASS=42 FAIL=0
reports: PASS=45 FAIL=0
related: PASS=35 FAIL=2   (speed checks under load; rerun alone: related: PASS=37 FAIL=0)
tracker: PASS=89 FAIL=0
demo: PASS=14 FAIL=0
routing evals: 165 passed, 0 failed (twice)
shellcheck: SKIPPED: not installed
```
The `related` speed flake is the separate open known issue.

## Performance (mean of 20 hook calls, ms, main → branch)
`ls -la src` 64 → 70 (rerun 62 → 59); `> docs/n.md` 98 → 93; `> src/a.js` 168 → 161; `sed -i` on docs 104 → 91;
`cp` into docs 106 → 107; `rm -rf docs/work/F-1` 96 → 83; `git checkout main` ~65 → ~83 (within +20 ms).
1000-file glob 0.30–0.39 s.

## Not verified
bash 5, Linux/GNU tools and case-sensitive file systems (CI covers Ubuntu bash 5 and shellcheck); zsh itself;
coverage (no command configured); the known issue's remaining items 5 and 9–18.

## Re-run after round 6 (comment-only change)
Changes 140fab4 and 5e75364 add only `# shellcheck disable` comments to `guard-bash.sh`. `bash tests/e2e.sh` at 140fab4:
`e2e: PASS=391 FAIL=0`. The QA verdict above stands. The PR #31 CI run (Ubuntu, with shellcheck, and macOS) covers
the lint and the full suite on bash 5.
