# QA: Shell guard: run-time targets, bash -c, find -delete, git stash, quoted substitutions, << in arithmetic, nohup/xargs

The `qa` subagent checked 6ea4c9b on 2026-12-14, in scratch fixtures only (`main/`: code blocked; `impl/`: an item at
implement). The hook ran under /bin/bash 3.2.

## Acceptance (requirement items 1–8, against the "After" column of requirement.md)
142 rows run straight through `template/.oomm/hooks/guard-bash.sh`: `checked 142, mismatches 0`.

| Item | Result | Evidence |
|------|--------|----------|
| 1. Redirect inside double-quoted `$()` | pass | block cases give 2; `echo "$(date)" > docs/n.md` and `git commit -m "$(cat docs/n.md)"` give 0 |
| 2. `<<` in arithmetic, quotes, here-string, comment | pass | the lines after `<<` are read (2); real heredocs and `git commit -m "$(cat <<EOF` give 0 |
| 3. `find -delete`, `-exec`, `-execdir`, `-fprint` | pass | `find src -name '*.js' -delete` gives 2; `find . -name '*.pyc' -delete` and `find docs … -delete` give 0 |
| 4. `git stash` | pass | with work.md modified at implement, `git stash`, `push`, `-u` and `push -- <work.md>` give 2; `push -- src` and `stash list` give 0; on main with code modified `git stash` gives 2 and `push -- docs` 0 |
| 5. `bash -c` / `sh -c` | pass | the `-c` string is read (2); `bash -c "$CMD"` and `bash <<EOF` give 2; `npm test`, `bash x.sh`, `bash -s < file` give 0 |
| 6. Run-time targets | pass | `"$f"`, `$(…)` and `> "$OUT"` refused at implement; on main `tmp=$(mktemp); > "$tmp"`, `"$TMPDIR/x"` and `"$HOME/…"` give 0 |
| 7. `nohup`, `xargs`, wrappers | pass | ten wrapper forms (`nice`, `timeout`, `sudo -u`, `env -i`, `command -p`, `time -p`, `stdbuf`, `exec -a`, …) give 2; `nohup npm test &` and `xargs grep` give 0 |
| 8. Over 1,000 paths | pass | a `git apply` patch adding 1,001 docs files gives 0 |

## Non-functional
| Target | Measured | Result |
|--------|----------|--------|
| Bounded time, fail closed on deep nesting | 40 and 1,500 nested `$(`: exit 2 in 0.06 s | pass |
| e2e timing lines | 1.1 MB command 0 s; 10,000 nested `${` 1 s; 1,500-path patch 0 s; 64-word loop 4 s; `find -delete` over 2,000 files 0 s; `git stash -u` with 2,000 files 1 s; 500-file patch 2 s | pass |
| Crafted commands that outlast the 30 s timeout | not fixed here: open known issue `2026-12-14-shell-guard-crafted-slow-commands-outlast-the-hook` | documented |

## Full suite
`OOMM_TEST_BASH=/bin/bash bash tests/run-all.sh`:
```
e2e: PASS=1142 FAIL=0
tools: PASS=120 FAIL=0
ci: PASS=106 FAIL=0
install: PASS=62 FAIL=0
init: PASS=42 FAIL=0
reports: PASS=45 FAIL=0
related: PASS=38 FAIL=0
tracker: PASS=89 FAIL=0
demo: PASS=14 FAIL=0
routing evals: 165 passed, 0 failed
routing evals: 165 passed, 0 failed (initiative tier off, feature tier trimmed)
All suites passed.
shellcheck: SKIPPED: not installed
```
Shellcheck isn't installed locally; CI's Ubuntu job runs it. The project has no coverage or build command.

## Exploratory and regressions
- Everyday commands on main, all 0: `ls`, `git status/log/diff/checkout`, `npm test`, `npm run build`, `rm -rf dist`,
  `grep -rn`, `git stash list/show/drop/clear`, `echo hi > /tmp/x`, `git commit -m "a -> b"`, `curl | jq`, a `for` loop
  over `*.js`, `cd src && ls`, `python3 -c`, `node -e`, `make test 2>&1 | tail` (23 commands).
- Everyday commands at implement, all 0: `npm test`, `git commit`, `git add -A`, `cat …/work.md`, `echo x > src/b.js`,
  `sed -i`, `git checkout -b`, `rm -rf dist build`, `mkdir -p src/x && touch src/x/y.js` (10 commands).
- Documented new refusals work as designed: `"$OUT"`, `$1`, `$BUILD_DIR` and `xargs rm` at implement give 2 (plan row 6.23).
- Docs: the CHANGELOG, the flow page and the known-issues register (6 fixed with `work_item`, 2 opened, the 2026-12-09
  umbrella updated, an improvement logged, README index matches) are correct.

## Defects
None. Not verified here: shellcheck (CI). Class (b) limits stay documented in the two 2026-12-14 known issues.

## Verdict
Passed.
