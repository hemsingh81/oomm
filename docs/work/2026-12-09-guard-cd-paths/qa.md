# QA: Shell guard ignores cd when resolving the files a command writes

Run by the `qa` subagent on 2026-12-10 against `main`, on `/bin/bash` 3.2 (the only bash on this machine;
bash 5 runs in CI on the pull request). Verdict: **pass**, no defects.

## Acceptance criteria
Each command was fed to `template/.oomm/hooks/guard-bash.sh` in a throwaway repository with no work item
(code blocked).

| Criterion (requirement *Expected*, plan revision 2) | Command | Result |
|---|---|---|
| A relative write after a `cd` is blocked (the original bypass) | `cd docs && echo x > ../src/a.js` | exit 2, "a relative path after a cd … Write it as an absolute path" (main: 0) |
| Still blocked, as on main | `cd /tmp && echo x > a.js` | exit 2 |
| Still blocked, as on main | `cd docs && echo x > notes.md` | exit 2 |
| Control, no `cd` | `echo x > src.txt` | exit 2 |
| Absolute targets judged as written | `cd docs && echo x > /tmp/out` | exit 0 |
| A `cd` inside quoted text doesn't count | `git commit -m "cd fix"; echo x >> docs/n.md` | exit 0 |
| Commands without a `cd` unchanged | `echo x > docs/n.md` | exit 0 |
| A branch after a `cd` is not a file | `cd docs && git checkout main` | exit 0 |

The rest of the plan's test list (round 8 attacks, `env`/`sudo`/`\cd`/`CDPATH`, spellings, keywords, git
restore and checkout operands, `%cd`, `work.md` after a `cd`, writes allowed once code may change) is
covered by `tests/e2e.sh`.

## Full test run
`bash tests/run-all.sh`, exit 0:
```
shellcheck: SKIPPED: not installed
e2e: PASS=277 FAIL=0
tools: PASS=120 FAIL=0
ci: PASS=106 FAIL=0
install: PASS=62 FAIL=0
init: PASS=42 FAIL=0
reports: PASS=43 FAIL=0
related: PASS=37 FAIL=0
tracker: PASS=89 FAIL=0
demo: PASS=14 FAIL=0
routing evals: 165 passed, 0 failed
routing evals: 165 passed, 0 failed (initiative tier off, feature tier trimmed)
All suites passed.
```
shellcheck isn't installed here; it runs (required) in the Ubuntu CI job. No coverage or build command is
configured.

## Re-run after the CI fix (2026-12-10)
Ubuntu CI found that a repository living under `/tmp` was not guarded; commit f961a1f fixed it. The `qa`
subagent re-ran the full suite (exit 0, e2e 277/0, all other counts as above) and checked a repository
under `/tmp` with code blocked:

| Command | Result |
|---|---|
| `echo x > <tmprepo>/src/a.js`, `cp … <tmprepo>/src/b.js`, `tee <tmprepo>/src/c.js` | exit 2 |
| `echo x > <tmprepo>/docs/n.md` | exit 0 (docs always editable) |
| `echo x > /tmp/qa-scratch.txt`, `echo x > /var/folders/zz/a.txt` | exit 0 (outside the repository) |
| `cd docs && echo x > ../src/a.js`, `cd /tmp && echo x > a.js`, `cd docs && echo x > notes.md` | exit 2 |

## Defects found
None.
